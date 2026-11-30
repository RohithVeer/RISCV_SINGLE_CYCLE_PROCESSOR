// Project : RISCV-I Single Cycle Processor
// Module  : Memory Boundary Test Bench
// Purpose : Verifies memory access behaviour at valid and invalid address boundaries.

`timescale 1ns/1ps

module memory_boundary_tb;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire debug_trap;
    wire [31:0] debug_trap_cause;

    integer errors;

    // DUT
    top dut (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_trap(debug_trap),
        .debug_trap_cause(debug_trap_cause)
    );

    // 10 ns clock period
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Execute a memory access program and verify trap status
    task run_memory_test;
        input [31:0] instruction_0;
        input [31:0] instruction_1;
        input [31:0] instruction_2;
        input [31:0] expected_cause;
        input expected_trap;
        input [8*32:1] test_name;

        begin
            // Reset processor and initialize program
            reset = 1'b1;

            dut.instruction_memory_inst.memory[0] = instruction_0;
            dut.instruction_memory_inst.memory[1] = instruction_1;
            dut.instruction_memory_inst.memory[2] = instruction_2;
            dut.instruction_memory_inst.memory[3] = 32'h0000006F;

            // Apply reset for three clock cycles
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            // Allow the program to execute
            repeat (8) @(posedge clk);
            #1;

            // Verify trap status and exception cause
            if (debug_trap === expected_trap) begin
                if (expected_trap == 1'b0) begin
                    $display("PASS: %0s | No trap", test_name);
                end
                else if (debug_trap_cause === expected_cause) begin
                    $display("PASS: %0s | Trap cause = %0d", test_name, debug_trap_cause);
                end
                else begin
                    $display("FAIL: %0s | Expected cause = %0d | Actual = %0d", test_name, expected_cause, debug_trap_cause);
                    errors = errors + 1;
                end
            end
            else begin
                $display("FAIL: %0s | Expected trap = %b | Actual trap = %b", test_name, expected_trap, debug_trap);
                errors = errors + 1;
            end
        end
    endtask

    // Verify a byte in data memory
    task check_memory_byte;
        input [31:0] address;
        input [7:0] expected_value;
        input [8*24:1] test_name;

        begin
            if (dut.data_memory_inst.memory[address] === expected_value) begin
                $display("PASS: %0s | Memory[%0d] = %h", test_name, address, dut.data_memory_inst.memory[address]);
            end
            else begin
                $display("FAIL: %0s | Memory[%0d] | Expected = %h | Actual = %h", test_name, address, expected_value, dut.data_memory_inst.memory[address]);
                errors = errors + 1;
            end
        end
    endtask

    // Verify a general-purpose register value
    task check_register;
        input [4:0] register_number;
        input [31:0] expected_value;
        input [8*24:1] test_name;

        begin
            if (dut.processor.register_file_inst.registers[register_number] === expected_value) begin
                $display("PASS: %0s | x%0d = %h", test_name, register_number, dut.processor.register_file_inst.registers[register_number]);
            end
            else begin
                $display("FAIL: %0s | x%0d | Expected = %h | Actual = %h", test_name, register_number, expected_value, dut.processor.register_file_inst.registers[register_number]);
                errors = errors + 1;
            end
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        // Initialize boundary test data
        dut.data_memory_inst.memory[255] = 8'h80;

        dut.data_memory_inst.memory[254] = 8'h34;
        dut.data_memory_inst.memory[255] = 8'h12;

        dut.data_memory_inst.memory[252] = 8'h78;
        dut.data_memory_inst.memory[253] = 8'h56;
        dut.data_memory_inst.memory[254] = 8'h34;
        dut.data_memory_inst.memory[255] = 8'h12;

        // Test 1: LB at the final valid byte address (0xFF)
        $display("");
        $display("TEST 1: LB At Final Valid Byte");
        $display("--------------------------------------------");

        run_memory_test(
            32'h0FF00093,  // ADDI x1,x0,255
            32'h00008183,  // LB x3,0(x1)
            32'h0000006F,
            32'd0,
            1'b0,
            "LB at 0xFF"
        );

        check_register(5'd3, 32'h00000012, "LB sign extension");

        // Test 2: LH at the final valid halfword address (0xFE)
        $display("");
        $display("TEST 2: LH At Final Valid Half Word");
        $display("--------------------------------------------");

        run_memory_test(
            32'h0FE00093,  // ADDI x1,x0,254
            32'h00009183,  // LH x3,0(x1)
            32'h0000006F,
            32'd0,
            1'b0,
            "LH at 0xFE"
        );

        check_register(5'd3, 32'h00001234, "LH result");

        // Test 3: LW at the final valid word address (0xFC)
        $display("");
        $display("TEST 3: LW At Final Valid Word");
        $display("--------------------------------------------");

        run_memory_test(
            32'h0FC00093,  // ADDI x1,x0,252
            32'h0000A183,  // LW x3,0(x1)
            32'h0000006F,
            32'd0,
            1'b0,
            "LW at 0xFC"
        );

        check_register(5'd3, 32'h12345678, "LW result");

        // Test 4: SB at the final valid byte address (0xFF)
        $display("");
        $display("TEST 4: SB At Final Valid Byte");
        $display("--------------------------------------------");

        dut.data_memory_inst.memory[255] = 8'hAA;

        run_memory_test(
            32'h0FF00093,  // ADDI x1,x0,255
            32'h05A00113,  // ADDI x2,x0,90
            32'h00208023,  // SB x2,0(x1)
            32'd0,
            1'b0,
            "SB at 0xFF"
        );

        check_memory_byte(32'd255, 8'h5A, "SB boundary write");

        // Test 5: SH at the final valid halfword address (0xFE)
        $display("");
        $display("TEST 5: SH At Final Valid Half Word");
        $display("--------------------------------------------");

        dut.data_memory_inst.memory[254] = 8'hAA;
        dut.data_memory_inst.memory[255] = 8'hBB;

        run_memory_test(
            32'h0FE00093,  // ADDI x1,x0,254
            32'h05A00113,  // ADDI x2,x0,90
            32'h00209023,  // SH x2,0(x1)
            32'd0,
            1'b0,
            "SH at 0xFE"
        );

        check_memory_byte(32'd254, 8'h5A, "SH lower byte");
        check_memory_byte(32'd255, 8'h00, "SH upper byte");

        // Test 6: SW at the final valid word address (0xFC)
        $display("");
        $display("TEST 6: SW At Final Valid Word");
        $display("--------------------------------------------");

        dut.data_memory_inst.memory[252] = 8'hAA;
        dut.data_memory_inst.memory[253] = 8'hBB;
        dut.data_memory_inst.memory[254] = 8'hCC;
        dut.data_memory_inst.memory[255] = 8'hDD;

        run_memory_test(
            32'h0FC00093,  // ADDI x1,x0,252
            32'h05A00113,  // ADDI x2,x0,90
            32'h0020A023,  // SW x2,0(x1)
            32'd0,
            1'b0,
            "SW at 0xFC"
        );

        check_memory_byte(32'd252, 8'h5A, "SW byte 0");
        check_memory_byte(32'd253, 8'h00, "SW byte 1");
        check_memory_byte(32'd254, 8'h00, "SW byte 2");
        check_memory_byte(32'd255, 8'h00, "SW byte 3");

        // Test 7: LW outside the memory range (0x100)
        $display("");
        $display("TEST 7: LW Out of Range");
        $display("--------------------------------------------");

        run_memory_test(
            32'h10000093,  // ADDI x1,x0,256
            32'h0000A183,  // LW x3,0(x1)
            32'h0000006F,
            32'd5,
            1'b1,
            "LW at 0x100"
        );

        // Test 8: SW outside the memory range (0x100)
        $display("");
        $display("TEST 8: SW Out of the Memory Range");
        $display("-----------------------------------------------");

        dut.data_memory_inst.memory[255] = 8'hA5;

        run_memory_test(
            32'h10000093,  // ADDI x1,x0,256
            32'h05A00113,  // ADDI x2,x0,90
            32'h0020A023,  // SW x2,0(x1)
            32'd7,
            1'b1,
            "SW at 0x100"
        );

        check_memory_byte(32'd255, 8'hA5, "SW out-of-range protection");

        // Final test summary
        $display("");
        $display(" --- RV32I MEMORY BOUNDARY TEST RESULT ---");
        $display("---------------------------------------------");

        if (errors == 0) begin
            $display("Memory Boundary Test Passed");
        end
        else begin
            $display("Memory Boundary Test Failed");
            $display("Total errors = %0d", errors);
        end
        $finish;
    end

endmodule

