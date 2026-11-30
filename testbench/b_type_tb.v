// Project : RISCV-I Single Cycle Processor
// Module  : B-Type Test Bench
// Purpose : Verifies conditional branch instructions and branch decision logic.

`timescale 1ns/1ps

module b_type_tb;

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

    // Check a processor register
    task check_register;
        input [4:0] register_number;
        input [31:0] expected_value;
        input [8*20:1] instruction_name;
        begin
            if (dut.processor.register_file_inst.registers[register_number] === expected_value) begin
                $display("PASS: %0s | x%0d = %h", instruction_name, register_number, dut.processor.register_file_inst.registers[register_number]);
            end
            else begin
                $display("FAIL: %0s | x%0d | Expected = %h | Actual = %h",instruction_name, register_number,expected_value, dut.processor.register_file_inst.registers[register_number]);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        // Initialize source registers
        dut.instruction_memory_inst.memory[0] = 32'h00A00093; // ADDI x1,x0,10
        dut.instruction_memory_inst.memory[1] = 32'h00A00113; // ADDI x2,x0,10
        dut.instruction_memory_inst.memory[2] = 32'hFFF00193; // ADDI x3,x0,-1
        dut.instruction_memory_inst.memory[3] = 32'h00100213; // ADDI x4,x0,1

        // BEQ: taken and not taken
        dut.instruction_memory_inst.memory[4] = 32'h00208463; // BEQ x1,x2,+8
        dut.instruction_memory_inst.memory[5] = 32'h00100513; // ADDI x10,x0,1 (skip)
        dut.instruction_memory_inst.memory[6] = 32'h00000013; // NOP

        dut.instruction_memory_inst.memory[7] = 32'h00408463; // BEQ x1,x4,+8
        dut.instruction_memory_inst.memory[8] = 32'h00100593; // ADDI x11,x0,1
        dut.instruction_memory_inst.memory[9] = 32'h00000013; // NOP

        // BNE: taken and not taken
        dut.instruction_memory_inst.memory[10] = 32'h00409463; // BNE x1,x4,+8
        dut.instruction_memory_inst.memory[11] = 32'h00100613; // ADDI x12,x0,1 (skip)
        dut.instruction_memory_inst.memory[12] = 32'h00000013; // NOP

        dut.instruction_memory_inst.memory[13] = 32'h00209463; // BNE x1,x2,+8
        dut.instruction_memory_inst.memory[14] = 32'h00100693; // ADDI x13,x0,1
        dut.instruction_memory_inst.memory[15] = 32'h00000013; // NOP

        // BLT: signed comparison
        dut.instruction_memory_inst.memory[16] = 32'h0041C463; // BLT x3,x4,+8
        dut.instruction_memory_inst.memory[17] = 32'h00100713; // ADDI x14,x0,1 (skip)
        dut.instruction_memory_inst.memory[18] = 32'h00000013; // NOP

        dut.instruction_memory_inst.memory[19] = 32'h00324463; // BLT x4,x3,+8
        dut.instruction_memory_inst.memory[20] = 32'h00100793; // ADDI x15,x0,1
        dut.instruction_memory_inst.memory[21] = 32'h00000013; // NOP

        // BGE: signed comparison
        dut.instruction_memory_inst.memory[22] = 32'h00325463; // BGE x4,x3,+8
        dut.instruction_memory_inst.memory[23] = 32'h00100813; // ADDI x16,x0,1 (skip)
        dut.instruction_memory_inst.memory[24] = 32'h00000013; // NOP

        dut.instruction_memory_inst.memory[25] = 32'h0041D463; // BGE x3,x4,+8
        dut.instruction_memory_inst.memory[26] = 32'h00100893; // ADDI x17,x0,1
        dut.instruction_memory_inst.memory[27] = 32'h00000013; // NOP

        // BLTU: unsigned comparison
        dut.instruction_memory_inst.memory[28] = 32'h00326463; // BLTU x4,x3,+8
        dut.instruction_memory_inst.memory[29] = 32'h00100913; // ADDI x18,x0,1 (skip)
        dut.instruction_memory_inst.memory[30] = 32'h00000013; // NOP

        dut.instruction_memory_inst.memory[31] = 32'h0041E463; // BLTU x3,x4,+8
        dut.instruction_memory_inst.memory[32] = 32'h00100993; // ADDI x19,x0,1
        dut.instruction_memory_inst.memory[33] = 32'h00000013; // NOP

        // BGEU: unsigned comparison
        dut.instruction_memory_inst.memory[34] = 32'h0041F463; // BGEU x3,x4,+8
        dut.instruction_memory_inst.memory[35] = 32'h00100A13; // ADDI x20,x0,1 (skip)
        dut.instruction_memory_inst.memory[36] = 32'h00000013; // NOP

        dut.instruction_memory_inst.memory[37] = 32'h00327463; // BGEU x4,x3,+8
        dut.instruction_memory_inst.memory[38] = 32'h00100A93; // ADDI x21,x0,1
        dut.instruction_memory_inst.memory[39] = 32'h00000013; // NOP

        // Stop program
        dut.instruction_memory_inst.memory[40] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow the processor to execute the program
        repeat (48) @(posedge clk);
        #1;

        // Verify branch execution results
        $display("");
        $display(" --- RV32I B-TYPE BRANCH TEST --- ");
        $display("---------------------------------------");

        // Source register values
        check_register(1, 32'h0000000A, "Source x1");
        check_register(2, 32'h0000000A, "Source x2");
        check_register(3, 32'hFFFFFFFF, "Source x3");
        check_register(4, 32'h00000001, "Source x4");

        // Taken branches: marker instructions must be skipped
        check_register(10, 32'h00000000, "BEQ taken");
        check_register(12, 32'h00000000, "BNE taken");
        check_register(14, 32'h00000000, "BLT taken");
        check_register(16, 32'h00000000, "BGE taken");
        check_register(18, 32'h00000000, "BLTU taken");
        check_register(20, 32'h00000000, "BGEU taken");

        // Not-taken branches: marker instructions must execute
        check_register(11, 32'h00000001, "BEQ not taken");
        check_register(13, 32'h00000001, "BNE not taken");
        check_register(15, 32'h00000001, "BLT not taken");
        check_register(17, 32'h00000001, "BGE not taken");
        check_register(19, 32'h00000001, "BLTU not taken");
        check_register(21, 32'h00000001, "BGEU not taken");

        // Verify final PC
        if (debug_pc == 32'h000000A0) begin
            $display("PASS: Final PC = %h", debug_pc);
        end
        else begin
            $display("FAIL: Final PC expected 000000A0, actual %h",
                debug_pc);
            errors = errors + 1;
        end

        // Verify trap status
        if (debug_trap == 1'b0) begin
            $display("PASS: Processor Trap Detected");
        end
        else begin
            $display("FAIL: Processor Trap Detected. Cause = %h",
                debug_trap_cause);
            errors = errors + 1;
        end

        // Test summary
        $display("");
        $display("-------------------------------------------");

        if (errors == 0)
            $display("B-TYPE TESTS PASSED");
        else
            $display("B-TYPE TESTS FAILED: %0d errors", errors);

        $finish;
    end
    
endmodule
