// Project : RISCV-I Single Cycle Processor
// Module  : J-Type Test Bench
// Purpose : Verifies jump and upper-immediate instruction operations

`timescale 1ns/1ps

module j_u_type_tb;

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
                $display("PASS: %0s | x%0d = %h", instruction_name, register_number,  dut.processor.register_file_inst.registers[register_number]);
            end
            else begin
                $display("FAIL: %0s | x%0d | Expected = %h | Actual = %h", instruction_name, register_number, expected_value, dut.processor.register_file_inst.registers[register_number]);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        // J-type and U-type test program

        dut.instruction_memory_inst.memory[0] = 32'h123450B7; // LUI x1,0x12345
        dut.instruction_memory_inst.memory[1] = 32'h00010117; // AUIPC x2,0x00010
        dut.instruction_memory_inst.memory[2] = 32'h00500193; // ADDI x3,x0,5
        dut.instruction_memory_inst.memory[3] = 32'h0080026F; // JAL x4,+8
        dut.instruction_memory_inst.memory[4] = 32'h00100293; // ADDI x5,x0,1 (skip)
        dut.instruction_memory_inst.memory[5] = 32'h00900313; // ADDI x6,x0,9
        dut.instruction_memory_inst.memory[6] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow the program to execute
        repeat (15) @(posedge clk);
        #1;

        // Verify register results
        $display("");
        $display(" --- RV32I J-TYPE AND U-TYPE TEST --- ");
        $display("-------------------------------------------");

        check_register(1, 32'h12345000, "LUI");
        check_register(2, 32'h00010004, "AUIPC");
        check_register(3, 32'h00000005, "ADDI setup");
        check_register(4, 32'h00000010, "JAL link address");
        check_register(5, 32'h00000000, "JAL skipped x5");
        check_register(6, 32'h00000009, "JAL target x6");

        // Verify final program counter
        if (debug_pc == 32'h00000018) begin
            $display("PASS: Final PC = %h", debug_pc);
        end
        else begin
            $display("FAIL: Expected PC = 00000018, Actual PC = %h", debug_pc);
            errors = errors + 1;
        end

        // Verify processor trap status
        if (debug_trap == 1'b0) begin
            $display("PASS: No Processor Trap Detected");
        end
        else begin
            $display("FAIL: Processor Trap Detected. Cause = %h", debug_trap_cause);
            errors = errors + 1;
        end

        // Test summary
        $display("");
        $display("-------------------------------------------");

        if (errors == 0)
            $display("J-TYPE AND U-TYPE TESTS PASSED");
        else
            $display("J-TYPE AND U-TYPE TESTS FAILED: %0d errors",
                errors);
        $finish;
    end

endmodule
