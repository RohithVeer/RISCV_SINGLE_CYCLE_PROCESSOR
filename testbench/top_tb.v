// Project : RISCV-I Single Cycle Processor
// Module  : Processor Top Test Bench
// Purpose : Verifies top-level processor integration, instruction execution, register updates, memory transactions, and trap status.	

`timescale 1ns/1ps

module top_tb;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire debug_trap;
    wire [31:0] debug_trap_cause;

    integer errors;

    //DUT
    top dut (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_trap(debug_trap),
        .debug_trap_cause(debug_trap_cause)
    );

    // 100 MHz simulation clock
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        errors = 0;
        reset = 1'b1;

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);

        #1 reset = 1'b0;

        // Allow the processor to execute the test program
        repeat (15) @(posedge clk);
        #1;

        // Display processor state
        $display("");
        $display(" --- RV32I PROCESSOR TEST RESULT --- ");
        $display(" ---------------------------------------- ");

        $display("PC        = %h", debug_pc);
        $display("x1        = %h", dut.processor.register_file_inst.registers[1]);
        $display("x2        = %h", dut.processor.register_file_inst.registers[2]);
        $display("x3        = %h", dut.processor.register_file_inst.registers[3]);
        $display("x4        = %h", dut.processor.register_file_inst.registers[4]);
        $display("x5        = %h", dut.processor.register_file_inst.registers[5]);
        $display("Memory[0] = %h", dut.data_memory_inst.memory[0]);
        $display("Trap      = %b", debug_trap);
        $display("Trap cause= %h", debug_trap_cause);

        // Verify register results
        if (dut.processor.register_file_inst.registers[1] !== 32'd5)
            errors = errors + 1;
        if (dut.processor.register_file_inst.registers[2] !== 32'd7)
            errors = errors + 1;
        if (dut.processor.register_file_inst.registers[3] !== 32'd12)
            errors = errors + 1;
        if (dut.processor.register_file_inst.registers[4] !== 32'd12)
            errors = errors + 1;
        if (dut.processor.register_file_inst.registers[5] !== 32'd9)
            errors = errors + 1;

        // Verify data memory write
        if (dut.data_memory_inst.memory[0] !== 8'd12)
            errors = errors + 1;

        // Verify trap status
        if (debug_trap !== 1'b0)
            errors = errors + 1;

        // Test summary
        $display("");

        if (errors == 0)
            $display("Processor Test Passed");
        else
            $display("Processor Test Failed : %0d errors", errors);

        $display("----------------------------------");
        $display("");

        $finish;
    end

endmodule

