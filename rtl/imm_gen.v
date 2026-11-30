// Project : RISCV-I Single Cycle Processor
// Module  : Immediate Generator
// Purpose : Extracts and sign-extends I, S, B, U, and J-type immediate values from the instruction.

`timescale 1ns/1ps

// RISC-V 32-bit Immediate Generator
module imm_gen (
    input  wire [31:0] instruction, // 32-bit instruction
    output reg  [31:0] immediate  );   // Sign-extended immediate

    wire [6:0] opcode;

    assign opcode = instruction[6:0];

    // Immediate generation based on instruction format
    always @(*) begin
        case (opcode)

            // I-type: Arithmetic, logical, loads and JALR
            7'b0010011, 7'b0000011, 7'b1100111: immediate = {{20{instruction[31]}}, instruction[31:20]};          
            
            // S-type: Store instructions
            7'b0100011: immediate = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};  

            // B-type: Conditional branch instructions
            7'b1100011: immediate = {{19{instruction[31]}}, instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0};              
        
            // U-type: LUI and AUIPC
            7'b0110111, 7'b0010111: immediate = {instruction[31:12], 12'b0};          

            // J-type: JAL
            7'b1101111: immediate = {{11{instruction[31]}}, instruction[31], instruction[19:12], instruction[20],instruction[30:21], 1'b0};               
            default: immediate = 32'b0;   				// Unsupported instruction format            
        endcase
    end
endmodule

