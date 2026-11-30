// Project : RISCV-I Single Cycle Processor
// Module  : Register File
// Purpose : Implements 32 general-purpose 32-bit registers with two asynchronous read ports, one synchronous write port, and a hardwired zero register.

`timescale 1ns/1ps

// 32 x 32-bit RISC-V Register File
module register_file (
    input  wire        clk,
    input  wire        reset,
    input  wire        reg_write,

    input  wire [4:0]  rs1,         // Read address 1
    input  wire [4:0]  rs2,         // Read address 2
    input  wire [4:0]  rd,          // Write address

    input  wire [31:0] write_data,  // Write data

    output wire [31:0] read_data1,  // Read data 1
    output wire [31:0] read_data2   // Read data 2
);

    // 32 registers, each 32 bits wide
    reg [31:0] registers [0:31];

    integer i;

    // Synchronous reset and register write
    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1)
                registers[i] <= 32'b0;
        end
        else if (reg_write && (rd != 5'd0)) begin
            registers[rd] <= write_data;
        end
    end

    // Asynchronous read ports; x0 always returns zero
    assign read_data1 = (rs1 == 5'd0) ? 32'b0 : registers[rs1];
    assign read_data2 = (rs2 == 5'd0) ? 32'b0 : registers[rs2];

endmodule
