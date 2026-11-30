// Project : RISCV-I Single Cycle Processor
// Module  : Fence Instruction Test Bench	
// Purpose : Verifies the implemented FENCE/FENCE.I instruction behaviour.

`timescale 1ns/1ps

module fence_instruction_tb;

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

    // Execute and verify one FENCE or FENCE.I instruction
    task run_test;
        input [31:0] instruction;
        input expected_trap;
        input [31:0] expected_cause;
        input [8*32:1] test_name;

        begin
            // Reset processor and initialize the test program
            reset = 1'b1;

            dut.instruction_memory_inst.memory[0] = instruction;
            dut.instruction_memory_inst.memory[1] = 32'h0000006F;

            // Apply reset for three clock cycles
            repeat (3) @(posedge clk);
            #1 reset = 1'b0;

            // Allow instruction execution
            repeat (4) @(posedge clk);
            #1;

            // Check trap status and exception cause
            if (debug_trap === expected_trap && (!expected_trap || debug_trap_cause === expected_cause)) begin
               $display("PASS: %0s | Trap=%b | Cause=%0d", test_name, debug_trap, debug_trap_cause);                         
            end
            else begin
                $display("FAIL: %0s | Trap=%b | Cause=%0d", test_name, debug_trap, debug_trap_cause);
                $display("Expected: Trap=%b | Cause=%0d", expected_trap, expected_cause);
                errors = errors + 1;
            end
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        $display("");
        $display(" --- Fence Instruction Tests ---");
        $display("-----------------------------------");

        // Legal FENCE: rd=0, rs1=0, funct3=000
        run_test( 32'h0FF0000F, 1'b0, 32'd0, "LEGAL FENCE" );
            
        // Invalid FENCE: rd != 0
        run_test(32'h0FF0008F, 1'b1, 32'd2, "FENCE INVALID RD");

        // Invalid FENCE: rs1 != 0
        run_test( 32'h0FF0800F, 1'b1, 32'd2, "FENCE INVALID RS1");
            

        // Invalid FENCE: unsupported funct3
        run_test(32'h0FF0100F, 1'b1, 32'd2, "FENCE INVALID FUNCT3");
            
        // Legal FENCE.I: exact encoding
        run_test( 32'h0000100F, 1'b0, 32'd0, "LEGAL FENCE.I");
            
        // Invalid FENCE.I: nonzero immediate
        run_test( 32'h0010100F, 1'b1, 32'd2, "FENCE.I INVALID IMMEDIATE");

        // Invalid FENCE.I: nonzero rd
        run_test( 32'h0000108F, 1'b1, 32'd2, "FENCE.I INVALID RD" );
            
        // Invalid FENCE.I: nonzero rs1
        run_test( 32'h0000900F, 1'b1, 32'd2, "FENCE.I INVALID RS1");

        // Final test summary
        $display("");
        $display("--- FENCE TEST RESULT ---");
        $display("-------------------------------");

        if (errors == 0) begin
            $display("FFence Tests Passed");
        end
        else begin
            $display("Fence Tests Failed");
            $display("Total errors = %0d", errors);
        end
        $finish;
    end

endmodule

