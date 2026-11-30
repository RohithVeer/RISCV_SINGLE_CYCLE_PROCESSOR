// Project : RISCV-I Single Cycle Processor
// Module  : SLTI/SLTIU Test Bench	
// Purpose : Verifies signed and unsigned immediate comparison operations.

`timescale 1ns/1ps

module slti_sltiu_tb;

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

    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        // SLTI and SLTIU test program
        dut.instruction_memory_inst.memory[0] = 32'hFFF00093; // ADDI x1,x0,-1
        dut.instruction_memory_inst.memory[1] = 32'h0010A113; // SLTI x2,x1,1
        dut.instruction_memory_inst.memory[2] = 32'h0010B193; // SLTIU x3,x1,1
        dut.instruction_memory_inst.memory[3] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow instructions to execute
        repeat (10) @(posedge clk);
        #1;

        // Verify signed and unsigned comparisons
        $display("");
        $display(" --- RV32I SLTI / SLTIU TEST --- ");
        $display(" ------------------------------------ ");

        check_register(1, 32'hFFFFFFFF, "ADDI -1");
        check_register(2, 32'h00000001, "SLTI signed comparison");
        check_register(3, 32'h00000000, "SLTIU unsigned comparison");
        check_register(0, 32'h00000000, "x0 hardwired zero");

        // Verify processor trap status
        if (debug_trap == 1'b0) begin
            $display("PASS: No processor trap");
        end
        else begin
            $display("FAIL: Processor trap detected. Cause = %h", debug_trap_cause);
            errors = errors + 1;
        end

        // Test summary
        $display("");
        $display("----------------------------------------------");

        if (errors == 0)
            $display("SLTI / SLTU Test Passed");
        else
            $display("SLTI / SLTIU Test Failed : %0d errors", errors);
        $finish;
    end

endmodule
