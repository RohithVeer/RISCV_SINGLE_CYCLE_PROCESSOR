// Project : RISCV-I Single Cycle Processor
// Module  : I-Type Test Bench
// Purpose : Verifies immediate-based arithmetic and logical instructions.

`timescale 1ns/1ps

module i_type_tb;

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

        #1;

        // Initialize source registers
        dut.instruction_memory_inst.memory[0] = 32'h00A00093; // ADDI x1,x0,10
        dut.instruction_memory_inst.memory[1] = 32'h00300113; // ADDI x2,x0,3
        dut.instruction_memory_inst.memory[2] = 32'hFF000193; // ADDI x3,x0,-16
        dut.instruction_memory_inst.memory[3] = 32'h00000193; // ADDI x3,x0,0

        // I-type arithmetic and logical instructions
        dut.instruction_memory_inst.memory[4] = 32'h00508193; // ADDI x3,x1,5
        dut.instruction_memory_inst.memory[5] = 32'h0050A213; // SLTI x4,x1,5
        dut.instruction_memory_inst.memory[6] = 32'h0050B293; // SLTIU x5,x1,5
        dut.instruction_memory_inst.memory[7] = 32'h00F0C313; // XORI x6,x1,15
        dut.instruction_memory_inst.memory[8] = 32'h00F0E393; // ORI x7,x1,15
        dut.instruction_memory_inst.memory[9] = 32'h00F0F413; // ANDI x8,x1,15

        // SLLI shift boundary tests
        dut.instruction_memory_inst.memory[10] = 32'h00009513; // SLLI x10,x1,0
        dut.instruction_memory_inst.memory[11] = 32'h00109593; // SLLI x11,x1,1
        dut.instruction_memory_inst.memory[12] = 32'h01F09613; // SLLI x12,x1,31

        // SRLI shift boundary tests
        dut.instruction_memory_inst.memory[13] = 32'h0000D693; // SRLI x13,x1,0
        dut.instruction_memory_inst.memory[14] = 32'h0010D713; // SRLI x14,x1,1
        dut.instruction_memory_inst.memory[15] = 32'h01F0D793; // SRLI x15,x1,31

        // Negative operand and SRAI tests
        dut.instruction_memory_inst.memory[16] = 32'hFF000813; // ADDI x16,x0,-16
        dut.instruction_memory_inst.memory[17] = 32'h40085893; // SRAI x17,x16,0
        dut.instruction_memory_inst.memory[18] = 32'h40185913; // SRAI x18,x16,1
        dut.instruction_memory_inst.memory[19] = 32'h41F85993; // SRAI x19,x16,31

        // Negative immediate arithmetic and logical tests
        dut.instruction_memory_inst.memory[20] = 32'hFFF08A13; // ADDI x20,x1,-1
        dut.instruction_memory_inst.memory[21] = 32'hFFF0CA93; // XORI x21,x1,-1
        dut.instruction_memory_inst.memory[22] = 32'hFFF0EB13; // ORI x22,x1,-1
        dut.instruction_memory_inst.memory[23] = 32'hFFF0FB93; // ANDI x23,x1,-1

        // Stop program
        dut.instruction_memory_inst.memory[24] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow all instructions to execute
        repeat (32) @(posedge clk);
        #1;

        // Verify I-type instruction results
        $display("");
        $display(" --- RV32I I-TYPE INSTRUCTION TEST --- ");
        $display("-------------------------------------------");

        check_register(3,  32'h0000000F, "ADDI");
        check_register(4,  32'h00000000, "SLTI");
        check_register(5,  32'h00000000, "SLTIU");
        check_register(6,  32'h00000005, "XORI");
        check_register(7,  32'h0000000F, "ORI");
        check_register(8,  32'h0000000A, "ANDI");

        // SLLI results
        check_register(10, 32'h0000000A, "SLLI shift 0");
        check_register(11, 32'h00000014, "SLLI shift 1");
        check_register(12, 32'h00000000, "SLLI shift 31");

        // SRLI results
        check_register(13, 32'h0000000A, "SRLI shift 0");
        check_register(14, 32'h00000005, "SRLI shift 1");
        check_register(15, 32'h00000000, "SRLI shift 31");

        // SRAI results
        check_register(16, 32'hFFFFFFF0, "Negative operand");
        check_register(17, 32'hFFFFFFF0, "SRAI shift 0");
        check_register(18, 32'hFFFFFFF8, "SRAI shift 1");
        check_register(19, 32'hFFFFFFFF, "SRAI shift 31");

        // Negative immediate results
        check_register(20, 32'h00000009, "ADDI negative imm");
        check_register(21, 32'hFFFFFFF5, "XORI negative imm");
        check_register(22, 32'hFFFFFFFF, "ORI negative imm");
        check_register(23, 32'h0000000A, "ANDI negative imm");

        // Verify processor trap status
        if (debug_trap == 1'b0) begin
            $display("PASS: No Trocessor trap");
        end
        else begin
            $display("FAIL: Processor Trap Detected. Cause = %h", debug_trap_cause);
            errors = errors + 1;
        ends

        // I- Tpye Test results
        $display("");
        $display("-------------------------------------------");

        if (errors == 0)
            $display("I-Type Test Passed");
        else
            $display("I-Type Test Failed : %0d errors", errors);
        $finish;
    end

endmodule
