// Project : RISCV-I Single Cycle Processor
// Module  : Data memory
// Purpose : Implements byte-addressable, little-endian data storage supporting byte, halfword, and word load/store operations.

module data_memory #(
    parameter BYTES = 256
) (
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] address,
    input  wire [31:0] write_data,
    input  wire [2:0]  funct3,

    output reg  [31:0] read_data,
    output reg         misaligned_fault,
    output reg         access_fault
);

    reg [7:0] memory [0:BYTES-1];

    integer i;
    integer access_size;

    // Initialize all memory locations to zero.
    initial begin
        for (i = 0; i < BYTES; i = i + 1)
            memory[i] = 8'b0;
    end

    // Determine access size and generate read data and faults.
    always @(*) begin
        read_data         = 32'b0;
        misaligned_fault  = 1'b0;
        access_fault      = 1'b0;
        access_size       = 0;

        if (mem_read || mem_write) begin
            // Decode the access width.
            case (funct3)
                3'b000: access_size = 1;             // LB / SB
                3'b001: access_size = 2;             // LH / SH
                3'b010: access_size = 4;             // LW / SW
                3'b100: if (mem_read) access_size = 1; // LBU
                3'b101: if (mem_read) access_size = 2; // LHU
                default: access_size = 0;
            endcase

            // Check natural alignment.
            if (access_size == 2 && address[0])
                misaligned_fault = 1'b1;
            else if (access_size == 4 && address[1:0] != 2'b00)
                misaligned_fault = 1'b1;

            // Check that the complete access is within memory.
            if (access_size != 0 &&
                (address >= BYTES || address > (BYTES - access_size)))
                access_fault = 1'b1;

            // Perform valid combinational reads.
            if (mem_read && access_size != 0 &&
                !misaligned_fault && !access_fault) begin
                case (funct3)
                    3'b000: read_data = {
                        {24{memory[address][7]}},
                        memory[address]
                    }; // LB

                    3'b001: read_data = {
                        {16{memory[address + 1][7]}},
                        memory[address + 1],
                        memory[address]
                    }; // LH

                    3'b010: read_data = {
                        memory[address + 3],
                        memory[address + 2],
                        memory[address + 1],
                        memory[address]
                    }; // LW

                    3'b100: read_data = {
                        24'b0,
                        memory[address]
                    }; // LBU

                    3'b101: read_data = {
                        16'b0,
                        memory[address + 1],
                        memory[address]
                    }; // LHU

                    default: read_data = 32'b0;
                endcase
            end
        end
    end

    // Perform valid stores on the rising clock edge.
    always @(posedge clk) begin
        if (mem_write && !misaligned_fault && !access_fault) begin
            case (funct3)
                3'b000: begin // SB
                    memory[address] <= write_data[7:0];
                end

                3'b001: begin // SH
                    memory[address]     <= write_data[7:0];
                    memory[address + 1] <= write_data[15:8];
                end

                3'b010: begin // SW
                    memory[address]     <= write_data[7:0];
                    memory[address + 1] <= write_data[15:8];
                    memory[address + 2] <= write_data[23:16];
                    memory[address + 3] <= write_data[31:24];
                end

                default: begin
                    // Unsupported store encoding: no write.
                end
            endcase
        end
    end

endmodule

