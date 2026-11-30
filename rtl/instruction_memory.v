// Project : RISCV-I Single Cycle Processor
// Module  : instruction Memory
// Purpose : Provides instruction storage and instruction fetching using the program counter, including instruction access and alignment checks.

`timescale 1ns/1ps

// RISC-V Instruction Memory (256 x 32-bit default)
module instruction_memory #(
    parameter WORDS = 256
) (
    input  wire [31:0] address,
    output wire [31:0] instruction,
    output wire        misaligned_fault,
    output wire        access_fault
);

    // Instruction ROM
    reg [31:0] memory [0:WORDS-1];

    integer i;

    // Initialize ROM with NOP instructions and demo program
    initial begin
        for (i = 0; i < WORDS; i = i + 1)
            memory[i] = 32'h00000013;

        // Default demonstration program
        memory[0] = 32'h00500093; // ADDI x1, x0, 5
        memory[1] = 32'h00700113; // ADDI x2, x0, 7
        memory[2] = 32'h002081B3; // ADD  x3, x1, x2
        memory[3] = 32'h00302023; // SW   x3, 0(x0)
        memory[4] = 32'h00002203; // LW   x4, 0(x0)
        memory[5] = 32'h00418463; // BEQ  x3, x4, 8
        memory[6] = 32'h00100293; // ADDI x5, x0, 1
        memory[7] = 32'h00900293; // ADDI x5, x0, 9
        memory[8] = 32'h0000006F; // JAL  x0, 0
    end

    // Check 4-byte instruction alignment
    assign misaligned_fault = (address[1:0] != 2'b00);

    // Check instruction memory address range
    assign access_fault = (address >= (WORDS * 4));

    // Fetch instruction or return NOP on an invalid address
    assign instruction = (misaligned_fault || access_fault) ? 32'h00000013 : memory[address[31:2]];       
        
endmodule

