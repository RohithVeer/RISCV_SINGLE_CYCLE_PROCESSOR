// Project : RISCV-I Single Cycle Processor
// Module  : R-Type Test ench
// Purpose : Verifies RV32I register-register arithmetic, logical, and shift instructions.

`timescale 1ns/1ps

module r_type_tb;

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
                $display("FAIL: %0s | x%0d | Expected = %h | Actual = %h", instruction_name, register_number, expected_value, dut.processor.register_file_inst.registers[register_number]);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        reset = 1'b1;

        // Wait for instruction memory initialization
        #1;

        // Initialize source registers
        dut.instruction_memory_inst.memory[0] = 32'h00A00093; // ADDI x1,x0,10
        dut.instruction_memory_inst.memory[1] = 32'h00300113; // ADDI x2,x0,3
        dut.instruction_memory_inst.memory[2] = 32'hFF000513; // ADDI x10,x0,-16

        // R-type instruction program
        dut.instruction_memory_inst.memory[3]  = 32'h002081B3; // ADD x3,x1,x2
        dut.instruction_memory_inst.memory[4]  = 32'h40208233; // SUB x4,x1,x2
        dut.instruction_memory_inst.memory[5]  = 32'h002092B3; // SLL x5,x1,x2
        dut.instruction_memory_inst.memory[6]  = 32'h00112333; // SLT x6,x2,x1
        dut.instruction_memory_inst.memory[7]  = 32'h001133B3; // SLTU x7,x2,x1
        dut.instruction_memory_inst.memory[8]  = 32'h0020C433; // XOR x8,x1,x2
        dut.instruction_memory_inst.memory[9]  = 32'h0020D4B3; // SRL x9,x1,x2
        dut.instruction_memory_inst.memory[10] = 32'h402555B3; // SRA x11,x10,x2
        dut.instruction_memory_inst.memory[11] = 32'h0020E633; // OR x12,x1,x2
        dut.instruction_memory_inst.memory[12] = 32'h0020F6B3; // AND x13,x1,x2

        // Stop program
        dut.instruction_memory_inst.memory[13] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow the processor to execute the program
        repeat (20) @(posedge clk);
        #1;

        // Verify R-type instruction results
        $display("");
        $display(" --- RV32I R-TYPE INSTRUCTION TEST --- ");
        $display("-------------------------------------------");

        // Source register values
        check_register(1,  32'h0000000A, "ADDI x1");
        check_register(2,  32'h00000003, "ADDI x2");
        check_register(10, 32'hFFFFFFF0, "ADDI negative");

        // Arithmetic and logical operations
        check_register(3,  32'h0000000D, "ADD");
        check_register(4,  32'h00000007, "SUB");
        check_register(5,  32'h00000050, "SLL");
        check_register(6,  32'h00000001, "SLT");
        check_register(7,  32'h00000001, "SLTU");
        check_register(8,  32'h00000009, "XOR");
        check_register(9,  32'h00000001, "SRL");
        check_register(11, 32'hFFFFFFFE, "SRA");
        check_register(12, 32'h0000000B, "OR");
        check_register(13, 32'h00000002, "AND");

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
            $display("R-Type Test Passed");
        else
            $display("R-Type Test Failed : %0d errors", errors);

        $finish;
    end

endmodule
