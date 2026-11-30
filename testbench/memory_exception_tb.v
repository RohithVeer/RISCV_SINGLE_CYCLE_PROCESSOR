// Project : RISCV-I Single Cycle Processor
// Module  : Memory Exception Test Bench
// Purpose : Verifies data memory access faults, alignment exceptions, and associated handling.

`timescale 1ns/1ps

module memory_exception_tb;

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

    // Verify trap status, exception cause, and faulting PC
    task check_trap;
        input [31:0] expected_cause;
        input [31:0] expected_pc;
        input [8*32:1] test_name;

        begin
            if (debug_trap === 1'b1 && debug_trap_cause === expected_cause && debug_pc === expected_pc) begin
                $display("PASS: %0s | Trap=%b | Cause=%0d | PC=%h", test_name, debug_trap, debug_trap_cause, debug_pc);
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected: Trap=1 | Cause=%0d | PC=%h", expected_cause, expected_pc);
                $display("Actual:   Trap=%b | Cause=%0d | PC=%h", debug_trap, debug_trap_cause, debug_pc);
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
                $display("FAIL: %0s | Memory[%0d] | Expected=%h | Actual=%h", test_name, address, expected_value, dut.data_memory_inst.memory[address]);
                errors = errors + 1;
            end
        end
    endtask

    // Test 1: Misaligned load address
    task test_load_misaligned;
        begin
            $display("");
            $display("TEST 1: LOAD ADDRESS MISALIGNED");
            $display("-------------------------------------------");

            reset = 1'b1;

            // Program: ADDI x1,x0,65; LW x3,0(x1); JAL x0,0
            dut.instruction_memory_inst.memory[0] = 32'h04100093;
            dut.instruction_memory_inst.memory[1] = 32'h0000A183;
            dut.instruction_memory_inst.memory[2] = 32'h0000006F;

            // Apply reset and execute the program
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            repeat (8) @(posedge clk);
            #1;

            // Load address 0x41 must raise cause 4 at PC 0x04
            check_trap(32'd4, 32'h00000004, "LOAD MISALIGNED");

            // Verify the faulting load did not update x3
            if (dut.processor.register_file_inst.registers[3] === 32'b0) begin
                $display("PASS: Faulting load did not update x3");
            end
            else begin
                $display("FAIL: Faulting load modified x3");
                $display("Actual x3 = %h", dut.processor.register_file_inst.registers[3]);
                errors = errors + 1;
            end
        end
    endtask

    // Test 2: Load access fault
    task test_load_access_fault;
        begin
            $display("");
            $display("TEST 2: LOAD ACCESS FAULT");
            $display("-------------------------------------------");

            reset = 1'b1;

            // Program: ADDI x1,x0,256; LW x3,0(x1); JAL x0,0
            dut.instruction_memory_inst.memory[0] = 32'h10000093;
            dut.instruction_memory_inst.memory[1] = 32'h0000A183;
            dut.instruction_memory_inst.memory[2] = 32'h0000006F;

            // Apply reset and execute the program
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            repeat (8) @(posedge clk);
            #1;

            // Address 0x100 is outside the 256-byte memory
            check_trap(32'd5, 32'h00000004, "LOAD ACCESS FAULT");

            // Verify the faulting load did not update x3
            if (dut.processor.register_file_inst.registers[3] === 32'b0) begin
                $display("PASS: Faulting load did not update x3");
            end
            else begin
                $display("FAIL: Faulting load modified x3");
                $display("Actual x3 = %h", dut.processor.register_file_inst.registers[3]);
                errors = errors + 1;
            end
        end
    endtask

    // Test 3: Misaligned store address
    task test_store_misaligned;
        begin
            $display("");
            $display("TEST 3: STORE ADDRESS MISALIGNED");
            $display("-------------------------------------------");
            reset = 1'b1;

            // Initialize sentinel bytes
            dut.data_memory_inst.memory[65] = 8'hAA;
            dut.data_memory_inst.memory[66] = 8'hBB;
            dut.data_memory_inst.memory[67] = 8'hCC;
            dut.data_memory_inst.memory[68] = 8'hDD;

            // Program:
            // ADDI x1,x0,65
            // ADDI x2,x0,85
            // SW x2,0(x1)
            // JAL x0,0

            dut.instruction_memory_inst.memory[0] = 32'h04100093;
            dut.instruction_memory_inst.memory[1] = 32'h05500113;
            dut.instruction_memory_inst.memory[2] = 32'h0020A023;
            dut.instruction_memory_inst.memory[3] = 32'h0000006F;

            // Apply reset and execute the program
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            repeat (8) @(posedge clk);
            #1;

            // Store address 0x41 must raise cause 6 at PC 0x08
            check_trap(32'd6, 32'h00000008, "STORE MISALIGNED");

            // Verify that the rejected store did not modify memory
            check_memory_byte(32'd65, 8'hAA, "STORE BLOCKED");
            check_memory_byte(32'd66, 8'hBB, "STORE BLOCKED");
            check_memory_byte(32'd67, 8'hCC, "STORE BLOCKED");
            check_memory_byte(32'd68, 8'hDD, "STORE BLOCKED");
        end
    endtask

    // Test 4: Store access fault
    task test_store_access_fault;
        begin
            $display("");
            $display("TEST 4: STORE ACCESS FAULT");
            $display("-------------------------------------------");

            reset = 1'b1;

            // Initialize the final valid memory byte
            dut.data_memory_inst.memory[255] = 8'h5A;

            // Program:
            // ADDI x1,x0,256
            // ADDI x2,x0,85
            // SW x2,0(x1)
            // JAL x0,0

            dut.instruction_memory_inst.memory[0] = 32'h10000093;
            dut.instruction_memory_inst.memory[1] = 32'h05500113;
            dut.instruction_memory_inst.memory[2] = 32'h0020A023;
            dut.instruction_memory_inst.memory[3] = 32'h0000006F;

            // Apply reset and execute the program
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            repeat (8) @(posedge clk);
            #1;

            // Address 0x100 must raise cause 7 at PC 0x08
            check_trap(32'd7, 32'h00000008, "STORE ACCESS FAULT");

            // Verify that the rejected store did not modify memory
            check_memory_byte(32'd255, 8'h5A, "STORE BLOCKED");
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        reset = 1'b1;

        // Allow memory initialization to complete
        #1;

        // Run four independent exception scenarios
        test_load_misaligned();
        test_load_access_fault();
        test_store_misaligned();
        test_store_access_fault();

        // Final Test Results
        $display("");
        $display(" --- RV32I MEMORY EXCEPTION TEST RESULT --- ");
        $display(" --------------------------------------------- ");

        if (errors == 0) begin
            $display("Memory Exception Test Passed");
        end
        else begin
            $display("Memory Exception Test Failed");
            $display("Total errors = %0d", errors);
        end
        $finish;
    end

endmodule

