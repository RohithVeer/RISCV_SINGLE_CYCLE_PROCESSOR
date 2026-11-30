// Project : RISCV-I Single Cycle Processor
// Module  : Instruction Fetch Exception Testb Bench
// Purpose : Verifies instruction fetch alignment and access exception conditions.

`timescale 1ns/1ps

module instruction_fetch_exception_tb;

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
        .debug_trap_cause(debug_trap_cause) );

    // 10 ns clock generation
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Check trap status, cause and program counter
    task check_trap;
        input expected_trap;
        input [31:0] expected_cause;
        input [31:0] expected_pc;
        input [8*32:1] test_name;

        begin
            if (debug_trap === expected_trap && debug_pc === expected_pc && (!expected_trap || debug_trap_cause === expected_cause)) begin               
            $display("PASS: %0s | Trap=%b | Cause=%0d | PC=%h", test_name, debug_trap, debug_trap_cause, debug_pc);                                     
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected: Trap=%b Cause=%0d PC=%h", expected_trap, expected_cause, expected_pc);                         
                $display("Actual:   Trap=%b Cause=%0d PC=%h", debug_trap, debug_trap_cause, debug_pc);                         
                errors = errors + 1;
            end
        end
    endtask

    // Apply a fetch address and verify the exception response
    task run_fetch_test;
        input [31:0] target_address;
        input expected_trap;
        input [31:0] expected_cause;
        input [8*32:1] test_name;

        begin
            reset = 1'b1;
            repeat (3) @(posedge clk);
            #1;

            // Override PC to test the selected fetch address
            force dut.processor.pc = target_address;
            reset = 1'b0;

            // Wait for fetch exception processing
            #1;
            @(posedge clk);
            #1;

            check_trap( expected_trap, expected_cause, target_address, test_name);

           release dut.processor.pc;
            reset = 1'b1;
            #1;
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

       $display(" --- INSTRUCTION FETCH EXCEPTION TEST ---");
       
        // TEST 1: Valid instruction fetch
        run_fetch_test( 32'h00000000, 1'b0, 32'd0, "NORMAL FETCH");

        // TEST 2: Misaligned instruction address (cause 0)
        run_fetch_test( 32'h00000002, 1'b1, 32'd0, "MISALIGNED FETCH");            

        // TEST 3: Out-of-range instruction address (cause 1)
        run_fetch_test( 32'h00000400, 1'b1, 32'd1, "INSTRUCTION ACCESS FAULT");

        // Final test summary
        $display(" --- Fetch Exception Test Result ---");
        if (errors == 0)
            $display("Instruction Fetch Test Passed");
        else begin
            $display("Instruction Fetch Test Failed");
            $display("Total errors = %0d", errors);
        end
        $finish;
    end

endmodule

