// Project : RISCV-I Single Cycle Processor
// Module  : HINT Instruction Test Bench	
// Purpose : Verifies handling of supported HINT instruction encodings.

`timescale 1ns/1ps

module hint_instruction_tb;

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
        input [4:0] reg_num;
        input [31:0] expected;
        input [8*24:1] test_name;

        begin
            if (dut.processor.register_file_inst.registers[reg_num] === expected) begin
                $display("PASS: %0s | x%0d = %h", test_name, reg_num, dut.processor.register_file_inst.registers[reg_num]);
            end
            else begin
                $display("FAIL: %0s | x%0d | Expected=%h | Actual=%h", test_name, reg_num, expected, dut.processor.register_file_inst.registers[reg_num]);                         
                errors = errors + 1;
            end
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        // Initialize the test program
        dut.instruction_memory_inst.memory[0] = 32'h00500093; // ADDI x1,x0,5
        dut.instruction_memory_inst.memory[1] = 32'h00300113; // ADDI x2,x0,3

        // HINT instructions with destination register x0
        dut.instruction_memory_inst.memory[2] = 32'h00100013; // ADDI x0,x0,1
        dut.instruction_memory_inst.memory[3] = 32'h00208033; // ADD x0,x1,x2
        dut.instruction_memory_inst.memory[4] = 32'h00109013; // SLLI x0,x1,1

        // Normal instruction following the HINT instructions
        dut.instruction_memory_inst.memory[5] = 32'h00208193; // ADDI x3,x1,2

        // Stop program
        dut.instruction_memory_inst.memory[6] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow the program to execute
        repeat (12) @(posedge clk);
        #1;

        // Register verification
        $display("");
        $display("--- RV32I HINT INSTRUCTION TEST ---");
        $display("=-------------------------------------");

        check_register(5'd0, 32'h00000000, "x0 remains zero");
        check_register(5'd1, 32'h00000005, "Source x1 preserved");
        check_register(5'd2, 32'h00000003, "Source x2 preserved");
        check_register(5'd3, 32'h00000007, "Execution after HINTs");

        // Verify that no exception occurred
        if (debug_trap === 1'b0) begin
            $display("PASS: No processor trap");
        end
        else begin
            $display("FAIL: Trap detected, cause=%h", debug_trap_cause);
            errors = errors + 1;
        end

        // Final test Result
        $display("");

        if (errors == 0) begin
            $display("Hint Instruction Test Passed");
        end
        else begin
            $display("Hint INstruction Test Failed : %0d errors", errors);
        end
        $finish;
    end

endmodule

