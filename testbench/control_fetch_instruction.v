// Project : RISCV-I Single Cycle Processor
// Module  : Control Transfer Exception Test Bench
// Purpose : Verifies control-transfer instruction behaviour and associated fetch exceptions.

`timescale 1ns/1ps

module control_transfer_exception_tb;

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

    // Reset the processor between independent test scenarios
    task reset_cpu;
        begin
            reset = 1'b1;

            repeat (2) @(posedge clk);

            @(negedge clk);
            reset = 1'b0;

            #1;
        end
    endtask

    // Verify trap status, exception cause, and program counter
    task check_trap;
        input [8*40:1] test_name;
        input expected_trap;
        input [31:0] expected_cause;
        input [31:0] expected_pc;

        begin
            @(posedge clk);
            #1;

            if (debug_trap === expected_trap && debug_trap_cause === expected_cause && debug_pc === expected_pc) begin                
                $display("PASS: %0s | Trap=%b | Cause=%0d | PC=%h", test_name, debug_trap, debug_trap_cause, debug_pc);                         
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("      Expected: Trap=%b | Cause=%0d | PC=%h",  expected_trap, expected_cause, expected_pc);  
                $display("      Actual:   Trap=%b | Cause=%0d | PC=%h", debug_trap, debug_trap_cause, debug_pc);
                errors = errors + 1;
            end
        end
    endtask

    // Main test sequence
    initial begin
        reset = 1'b0;
        errors = 0;

        // Test 1: JAL with a misaligned target
        reset_cpu();

        // JAL x1, +2
        dut.instruction_memory_inst.memory[0] = 32'h002000EF;
        check_trap( "JAL MISALIGNED TARGET", 1'b1, 32'd0, 32'h00000000);
            
        // Test 2: JALR with a misaligned target
        reset_cpu();

        // JALR x5, 0(x1)
        dut.instruction_memory_inst.memory[0] = 32'h000082E7;

        // Initialize source register x1 = 2
        dut.processor.register_file_inst.registers[1] = 32'h00000002;
        check_trap( "JALR MISALIGNED TARGET", 1'b1, 32'd0, 32'h00000000 );

        // Test 3: Taken BEQ with a misaligned target
        reset_cpu();

        // BEQ x0, x0, +2
        dut.instruction_memory_inst.memory[0] = 32'h00000163;
        check_trap( "TAKEN BEQ MISALIGNED TARGET", 1'b1, 32'd0, 32'h00000000);            

        // Test 4: Not-taken BNE
        reset_cpu();

        // BNE x0, x0, +2; branch condition is false
        dut.instruction_memory_inst.memory[0] = 32'h00001163;
        check_trap( "NOT TAKEN BNE", 1'b0, 32'd0, 32'h00000004); 

        // Final test summary
        $display("");
        $display(" CONTROL TRANSFER EXCEPTION TEST RESULT");
        $display("-------------------------------------------");

        if (errors == 0) begin
            $display("Control Transfer Test Passed");
        end
        else begin
            $display("Control Transfer Test Failed");
            $display("Total errors = %0d", errors);
        end
        $finish;
    end

endmodule

