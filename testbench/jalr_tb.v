// Project : RISCV-I Single Cycle Processor
// Module  : JALR-Type Test Bench
// Purpose : Verifies indirect jump target calculation and return-address generation.

`timescale 1ns/1ps

module jalr_tb;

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

    // Check processor trap and exception cause
    task check_trap;
        input [31:0] expected_cause;
        input [8*24:1] test_name;
        begin
            if (debug_trap === 1'b1 && debug_trap_cause === expected_cause) begin
                $display("PASS: %0s | Trap cause = %0d", test_name, debug_trap_cause);
            end
            else begin
                $display("FAIL: %0s | Expected cause = %0d | Actual trap = %b, cause = %0d", test_name, expected_cause, debug_trap, debug_trap_cause);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        // Test 1: Normal JALR execution
        $display("");
        $display(" --- RV32I JALR NORMAL TEST --- ");
        $display(" ------------------------------------");

        reset = 1'b1;

        dut.instruction_memory_inst.memory[0] = 32'h02000093; // ADDI x1,x0,32
        dut.instruction_memory_inst.memory[1] = 32'h00108167; // JALR x2,1(x1)
        dut.instruction_memory_inst.memory[2] = 32'h06300193; // ADDI x3,x0,99 (skip)
        dut.instruction_memory_inst.memory[8] = 32'h02A00213; // ADDI x4,x0,42
        dut.instruction_memory_inst.memory[9] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow the program to execute
        repeat (10) @(posedge clk);
        #1;

        // Verify JALR link address and target execution
        check_register(2, 32'h00000008, "JALR link address");
        check_register(3, 32'h00000000, "JALR skipped instruction");
        check_register(4, 32'h0000002A, "JALR target execution");

        // Verify final PC
        if (debug_pc == 32'h00000024) begin
            $display("PASS: JALR final PC = %h", debug_pc);
        end
        else begin
            $display("FAIL: JALR final PC | Expected = 00000024 | Actual = %h", debug_pc);
            errors = errors + 1;
        end

        // Verify no exception occurred
        if (debug_trap == 1'b0) begin
            $display("PASS: No Processor Trap Detected");
        end
        else begin
            $display("FAIL: Unexpected trap | Cause = %0d", debug_trap_cause);
            errors = errors + 1;
        end

        // Test 2: JALR misaligned target
        $display("");
        $display(" --- JALR MISALIGNED TARGET TEST --- ");
        $display(" -------------------------------------------");

        reset = 1'b1;

        dut.instruction_memory_inst.memory[0] = 32'h02100093; // ADDI x1,x0,33
        dut.instruction_memory_inst.memory[1] = 32'h00108167; // JALR x2,1(x1)
        dut.instruction_memory_inst.memory[2] = 32'h0000006F; // Fallback JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow the exception to occur
        repeat (5) @(posedge clk);
        #1;

        // Verify instruction-address-misaligned exception
        check_trap(32'd0, "JALR misaligned target");

        // Link-register write must be suppressed on exception
        check_register(2, 32'h00000000, "JALR fault link suppression");

        // PC must remain at the faulting instruction
        if (debug_pc == 32'h00000004) begin
            $display("PASS: PC remains at faulting JALR");
        end
        else begin
            $display("FAIL: Faulting PC | Expected = 00000004 | Actual = %h", debug_pc);
            errors = errors + 1;
        end

        // Final test results
        $display("");
        $display(" --- JALR TEST RESULTS ---");
        $display(" ------------------------------ ");

        if (errors == 0)
            $display("JALR Test Passed");
        else
            $display("JALR Test Failed : %0d errors", errors);
        $finish;
    end

endmodule
