// Project : RISCV-I Single Cycle Processor
// Module  : Illegal Instruction Testbench	
// Purpose : Verifies illegal or unsupported instruction detection and trap handling.

`timescale 1ns/1ps

module illegal_instruction_tb;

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

    // Verify a general-purpose register value
    task check_register;
        input [4:0] register_number;
        input [31:0] expected_value;
        input [8*32:1] test_name;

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

    // Verify a byte in data memory
    task check_memory;
        input [31:0] address;
        input [7:0] expected_value;

        begin
            if (dut.data_memory_inst.memory[address] === expected_value) begin
                $display("PASS: Memory[%0d] unchanged = %h", address, dut.data_memory_inst.memory[address]);
            end
            else begin
                $display("FAIL: Memory[%0d] | Expected = %h | Actual = %h", address, expected_value, dut.data_memory_inst.memory[address]);
                errors = errors + 1;
            end
        end
    endtask

    // Execute and verify one illegal instruction
    task run_illegal_test;
        input [31:0] illegal_instruction;
        input [8*40:1] test_name;

        begin
            $display("");
            $display("TEST: %0s", test_name);
            $display("-------------------------------------------");

            // Reset processor and initialize sentinel memory
            reset = 1'b1;
            dut.data_memory_inst.memory[64] = 8'hA5;

            // Program:
            // 0x00: ADDI x1,x0,64
            // 0x04: ADDI x5,x0,42
            // 0x08: Illegal instruction under test
            // 0x0C: ADDI x6,x0,99 (must not execute)
            // 0x10: JAL x0,0

            dut.instruction_memory_inst.memory[0] = 32'h04000093;
            dut.instruction_memory_inst.memory[1] = 32'h02A00293;
            dut.instruction_memory_inst.memory[2] = illegal_instruction;
            dut.instruction_memory_inst.memory[3] = 32'h06300313;
            dut.instruction_memory_inst.memory[4] = 32'h0000006F;

            // Apply reset for three clock cycles
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            // Allow execution to reach the illegal instruction
            repeat (7) @(posedge clk);
            #1;

            // Verify illegal instruction exception
            if (debug_trap === 1'b1 && debug_trap_cause === 32'd2) begin

                $display("PASS: Illegal instruction trap | Cause = %0d", debug_trap_cause);
            end
            else begin
                $display("FAIL: Expected trap = 1, cause = 2");
                $display(" Actual trap = %b, cause = %0d", debug_trap, debug_trap_cause);

                errors = errors + 1;
            end

            // Verify instructions preceding the exception executed
            check_register(5'd1, 32'd64, "Setup base address");
            check_register(5'd5, 32'd42, "Setup source register");

            // Verify the instruction following the exception did not execute
            check_register(5'd6, 32'd0, "Illegal instruction stops execution");

            // Verify PC remains at the faulting instruction
            if (debug_pc === 32'd8) begin
                $display("PASS: PC remains at illegal instruction = %h",debug_pc);
            end
            else begin
                $display("FAIL: PC | Expected = 00000008 | Actual = %h",debug_pc);
                errors = errors + 1;
            end

            // Verify that the exception caused no memory modification
            check_memory(32'd64, 8'hA5);
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        $display("");
        $display(" --- RV32I ILLEGAL INSTRUCTION TEST ---");
        $display("------------------------------------------");

        // Test 1: Unsupported opcode
        run_illegal_test( 32'h0000007B, "UNSUPPORTED OPCODE");
            
       // Test 2: Invalid R-type funct7
        run_illegal_test( 32'h02108333, "INVALID R-TYPE FUNCT7"); 

        // Test 3: Invalid SLLI encoding
        run_illegal_test( 32'h02109313, "INVALID SLLI ENCODING");

        // Test 4: Invalid LOAD funct3
        run_illegal_test( 32'h0000B303, "INVALID LOAD FUNCT3");                      

        // Test 5: Invalid STORE funct3
        run_illegal_test(32'h0050B1A3, "INVALID STORE FUNCT3");

        // Test 6: Invalid JALR funct3
        run_illegal_test(32'h00009367, "INVALID JALR FUNCT3" );
            
        // Test 7: Reserved branch funct3 = 010
        run_illegal_test( 32'h00002063, "INVALID BRANCH FUNCT3 - 010");                        

        // Test 8: Reserved branch funct3 = 011
        run_illegal_test( 32'h00003063, "INVALID BRANCH FUNCT3 - 011");                   

        // Test 9: Invalid SRLI encoding
        run_illegal_test( 32'h0210D313, "INVALID SRLI ENCODING");      

        // Test 10: Invalid SRAI encoding
        run_illegal_test( 32'h2210D313, "INVALID SRAI ENCODING");          
            
        // Test 11: Invalid R-type AND funct7
        run_illegal_test(32'h4020F333, "INVALID R-TYPE AND FUNCT7");           

        // Final test Results
        $display("");
        $display(" --- ILLEGAL INSTRUCTION TEST RESULT ---");
        $display(" ------------------------------------------- ");

        if (errors == 0) begin
            $display("Illegal Instruction Test Passed");
        end
        else begin
            $display("Illegal Instruction Test Failed");
            $display("Total errors = %0d", errors);
        end
        $finish;
    end

endmodule

