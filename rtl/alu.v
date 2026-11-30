// Project : RISCV-I Single Cycle Processor
// Module  : 32-bit Arithmetic Logic Unit (ALU)
// Purpose : Performs arithmetic, logical, comparison, and shift operations required by RV32I instructions.

`timescale 1ns/1ps

module alu (
    input  wire [31:0] src_a,       // Source operand A
    input  wire [31:0] src_b,       // Source operand B
    input  wire [3:0]  alu_control, // ALU operation select
    output reg  [31:0] result       // Operation result
);

    // ALU operation encoding
    localparam ALU_ADD  = 4'd0; // Addition
    localparam ALU_SUB  = 4'd1; // Subtraction
    localparam ALU_SLL  = 4'd2; // Logical left shift
    localparam ALU_SLT  = 4'd3; // Signed comparison
    localparam ALU_SLTU = 4'd4; // Unsigned comparison
    localparam ALU_XOR  = 4'd5; // Bitwise XOR
    localparam ALU_SRL  = 4'd6; // Logical right shift
    localparam ALU_SRA  = 4'd7; // Arithmetic right shift
    localparam ALU_OR   = 4'd8; // Bitwise OR
    localparam ALU_AND  = 4'd9; // Bitwise AND

    // Combinational ALU operation selection
    always @(*) begin
        case (alu_control) 										
            ALU_ADD: result = src_a + src_b;						                // Arithmetic operations
            ALU_SUB: result = src_a - src_b;  			
            ALU_SLL: result = src_a << src_b[4:0];					                // Shift operations (shift amount: 0 to 31)
            ALU_SRL: result = src_a >> src_b[4:0];
            ALU_SRA: result = $signed(src_a) >>> src_b[4:0];		
            ALU_SLT:  result = ($signed(src_a) < $signed(src_b)) ? 32'd1 : 32'd0;	// Comparison operations (result: 1 or 0)
            ALU_SLTU: result = (src_a < src_b) ? 32'd1 : 32'd0;  			
            ALU_XOR: result = src_a ^ src_b;						                // Bitwise logical operations
            ALU_OR:  result = src_a | src_b;
            ALU_AND: result = src_a & src_b;  
            default: result = 32'b0;							                    // Default result for undefined operation codes
        endcase
    end

endmodule