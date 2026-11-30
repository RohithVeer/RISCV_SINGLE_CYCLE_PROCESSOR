// Project : RISCV-I Single Cycle Processor
// Module  : Top
// Purpose : Integrates the instruction memory, datapath, and data memory to form the complete single-cycle RV32I processor.

`timescale 1ns/1ps

module top (
    input  wire        clk,
    input  wire        reset,

    output wire [31:0] debug_pc,
    output wire        debug_trap,
    output wire [31:0] debug_trap_cause
);

    // Instruction memory interface
    wire [31:0] instruction;
    wire instruction_misaligned;
    wire instruction_access_fault;

    // Data memory interface
    wire [31:0] memory_read_data;
    wire memory_misaligned;
    wire memory_access_fault;

    wire memory_read;
    wire memory_write;

    wire [31:0] memory_address;
    wire [31:0] memory_write_data;
    wire [2:0] memory_funct3;

    // Instruction memory
    instruction_memory instruction_memory_inst (
        .address(debug_pc),
        .instruction(instruction),
        .misaligned_fault(instruction_misaligned),
        .access_fault(instruction_access_fault)
    );

    // Data memory
    data_memory data_memory_inst (
        .clk(clk),
        .mem_read(memory_read),
        .mem_write(memory_write),
        .address(memory_address),
        .write_data(memory_write_data),
        .funct3(memory_funct3),
        .read_data(memory_read_data),
        .misaligned_fault(memory_misaligned),
        .access_fault(memory_access_fault)
    );

    // Processor datapath
    data_path processor (
        .clk(clk),
        .reset(reset),
        .instruction(instruction),
        .instruction_misaligned(instruction_misaligned),
        .instruction_access_fault(instruction_access_fault),
        .memory_read_data(memory_read_data),
        .memory_misaligned(memory_misaligned),
        .memory_access_fault(memory_access_fault),
        .pc(debug_pc),
        .memory_read(memory_read),
        .memory_write(memory_write),
        .memory_address(memory_address),
        .memory_write_data(memory_write_data),
        .memory_funct3(memory_funct3),
        .trap(debug_trap),
        .trap_cause(debug_trap_cause)
    );

endmodule

