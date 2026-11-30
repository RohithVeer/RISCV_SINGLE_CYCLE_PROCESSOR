// Project : RISCV-I Single Cycle Processor
// Module  : System Instruction Testbench	
// Purpose : Verifies supported system instruction behaviour, including ECALL and EBREAK handling.

`timescale 1ns/1ps

module system_instruction_tb;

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

    // Check a general-purpose register value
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

    // Check a byte in data memory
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

    // Execute and verify one SYSTEM instruction
    task run_system_test;
        input [31:0] system_instruction;
        input [31:0] expected_cause;
        input [8*40:1] test_name;

        begin
            $display("");
            $display("TEST: %0s", test_name);
            $display("-------------------------------------------");

            // Reset the processor and initialize sentinel data
            reset = 1'b1;
            dut.data_memory_inst.memory[64] = 8'hA5;

            // Program:
            // 0x00: ADDI x1,x0,64
            // 0x04: ADDI x5,x0,42
            // 0x08: SYSTEM instruction under test
            // 0x0C: ADDI x6,x0,99 (must not execute)
            // 0x10: JAL x0,0

            dut.instruction_memory_inst.memory[0] = 32'h04000093;
            dut.instruction_memory_inst.memory[1] = 32'h02A00293;
            dut.instruction_memory_inst.memory[2] = system_instruction;
            dut.instruction_memory_inst.memory[3] = 32'h06300313;
            dut.instruction_memory_inst.memory[4] = 32'h0000006F;

            // Apply reset for three clock cycles
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            // Allow execution to reach the SYSTEM instruction
            repeat (7) @(posedge clk);
            #1;

            // Verify exception cause
            if (debug_trap === 1'b1 && debug_trap_cause === expected_cause) begin
              $display("PASS: Trap detected | Cause = %0d", debug_trap_cause);              
            end
            else begin
                $display("FAIL: Trap | Expected = 1, Cause = %0d", expected_cause);         
                $display("Actual = %b, Cause = %0d", debug_trap, debug_trap_cause);
                errors = errors + 1;
            end

            // Verify instructions executed before the exception
            check_register(5'd1, 32'h00000040, "Setup base address");
            check_register(5'd5, 32'h0000002A, "Setup source register");

            // Verify the instruction following SYSTEM did not execute
            check_register(5'd6, 32'h00000000, "Following instruction blocked");

            // Verify the PC remains at the faulting instruction
            if (debug_pc === 32'h00000008) begin
                $display("PASS: PC remains at SYSTEM instruction = %h", debug_pc);
            end
            else begin
                $display("FAIL: PC | Expected = 00000008 | Actual = %h", debug_pc);                         
                errors = errors + 1;
            end

            // Verify that no memory side effect occurred
            check_memory(32'd64, 8'hA5);
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        $display("");
        $display(" --- RV32I SYSTEM INSTRUCTION TEST ---");
        $display("----------------------------------------");

        // ECALL: machine-mode environment call, cause 11
        run_system_test( 32'h00000073, 32'd11, "ECALL MACHINE MODE");

        // EBREAK: breakpoint exception, cause 3
        run_system_test( 32'h00100073, 32'd3, "EBREAK BREAKPOINT");

        // MRET is unsupported and must raise an illegal instruction trap
        run_system_test( 32'h30200073, 32'd2, "UNSUPPORTED MRET INSTRUCTION"  );         
            
        // Final test summary
        $display("");
        $display(" --- System Instruction Test Result ---");
        $display("----------------------------------------");

        if (errors == 0) begin
            $display("SYSTEM INSTRUCTION TEST PASSED");
        end
        else begin
            $display("SYSTEM INSTRUCTION TEST FAILED");
            $display("Total errors = %0d", errors);
        end

        $display("----------------------------------------");
        $finish;
    end

endmodule

