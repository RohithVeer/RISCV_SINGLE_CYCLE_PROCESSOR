// Project:  RISCV-I Single Cycle Processor
// Module :  Datapath
// Purpose : Implements instruction decoding, operand selection, ALU control, branch evaluation, memory control, writeback, and exception handling.    

module data_path (
    input wire clk,
    input wire reset,

    input wire [31:0] instruction,

    input wire instruction_misaligned,
    input wire instruction_access_fault,

    input wire [31:0] memory_read_data,
    input wire memory_misaligned,
    input wire memory_access_fault,

    output reg [31:0] pc,

    output reg memory_read,
    output reg memory_write,
    output reg [31:0] memory_address,
    output reg [31:0] memory_write_data,
    output reg [2:0] memory_funct3,

    output reg trap,
    output reg [31:0] trap_cause
);

    // Instruction opcodes.
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_IMM    = 7'b0010011;
    localparam OP_AUIPC  = 7'b0010111;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_REG    = 7'b0110011;
    localparam OP_LUI    = 7'b0110111;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_SYSTEM = 7'b1110011;

    // ALU operation encodings.
    localparam ALU_ADD  = 4'd0;
    localparam ALU_SUB  = 4'd1;
    localparam ALU_SLL  = 4'd2;
    localparam ALU_SLT  = 4'd3;
    localparam ALU_SLTU = 4'd4;
    localparam ALU_XOR  = 4'd5;
    localparam ALU_SRL  = 4'd6;
    localparam ALU_SRA  = 4'd7;
    localparam ALU_OR   = 4'd8;
    localparam ALU_AND  = 4'd9;

    // Instruction fields.
    wire [6:0] opcode;
    wire [4:0] rd;
    wire [4:0] rs1;
    wire [4:0] rs2;
    wire [2:0] funct3;
    wire [6:0] funct7;

    wire [31:0] immediate;

    // Register-file signals.
    wire [31:0] register_data1;
    wire [31:0] register_data2;

    // ALU signals.
    reg [31:0] alu_src_a;
    reg [31:0] alu_src_b;
    reg [3:0] alu_control;
    wire [31:0] alu_result;

    // Writeback and control signals.
    reg [31:0] writeback_data;
    reg register_write;

    reg [31:0] next_pc;
    reg [31:0] branch_target;
    reg branch_taken;
    reg valid_instruction;
    reg [31:0] effective_address;

    // Decode instruction fields.
    assign opcode = instruction[6:0];
    assign rd     = instruction[11:7];
    assign funct3 = instruction[14:12];
    assign rs1    = instruction[19:15];
    assign rs2    = instruction[24:20];
    assign funct7 = instruction[31:25];

    // Immediate generator.
    imm_gen imm_gen_inst (
        .instruction(instruction),
        .immediate(immediate)
    );

    // Register file.
    register_file register_file_inst (
        .clk(clk),
        .reset(reset),
        .reg_write(register_write),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(writeback_data),
        .read_data1(register_data1),
        .read_data2(register_data2)
    );

    // Arithmetic logic unit.
    alu alu_inst (
        .src_a(alu_src_a),
        .src_b(alu_src_b),
        .alu_control(alu_control),
        .result(alu_result)
    );

    // Combinational instruction decode and datapath control.
    always @(*) begin
        // Default ALU and writeback selections.
        alu_src_a = register_data1;
        alu_src_b = register_data2;
        alu_control = ALU_ADD;

        writeback_data = alu_result;
        register_write = 1'b0;

        // Default memory controls.
        memory_read = 1'b0;
        memory_write = 1'b0;
        memory_address = 32'b0;
        memory_write_data = register_data2;
        memory_funct3 = funct3;

        // Default PC and branch controls.
        branch_taken = 1'b0;
        branch_target = pc + immediate;
        next_pc = pc + 32'd4;

        // Calculate the effective address for loads and stores.
        effective_address = register_data1 + immediate;

        // Assume the instruction is valid until decoded otherwise.
        valid_instruction = 1'b1;

        // Suppress decoding when instruction fetch reports a fault.
        if (instruction_misaligned || instruction_access_fault) begin
            valid_instruction = 1'b0;
        end
        else begin
            case (opcode)

                // R-type arithmetic and logical instructions.
                OP_REG: begin
                    alu_src_a = register_data1;
                    alu_src_b = register_data2;

                    case (funct3)
                        3'b000: begin
                            if (funct7 == 7'b0000000)
                                alu_control = ALU_ADD;
                            else if (funct7 == 7'b0100000)
                                alu_control = ALU_SUB;
                            else
                                valid_instruction = 1'b0;
                        end

                        3'b001: begin
                            alu_control = ALU_SLL;
                            if (funct7 != 7'b0000000)
                                valid_instruction = 1'b0;
                        end

                        3'b010: begin
                            alu_control = ALU_SLT;
                            if (funct7 != 7'b0000000)
                                valid_instruction = 1'b0;
                        end

                        3'b011: begin
                            alu_control = ALU_SLTU;
                            if (funct7 != 7'b0000000)
                                valid_instruction = 1'b0;
                        end

                        3'b100: begin
                            alu_control = ALU_XOR;
                            if (funct7 != 7'b0000000)
                                valid_instruction = 1'b0;
                        end

                        3'b101: begin
                            if (funct7 == 7'b0000000)
                                alu_control = ALU_SRL;
                            else if (funct7 == 7'b0100000)
                                alu_control = ALU_SRA;
                            else
                                valid_instruction = 1'b0;
                        end

                        3'b110: begin
                            alu_control = ALU_OR;
                            if (funct7 != 7'b0000000)
                                valid_instruction = 1'b0;
                        end

                        3'b111: begin
                            alu_control = ALU_AND;
                            if (funct7 != 7'b0000000)
                                valid_instruction = 1'b0;
                        end

                        default: valid_instruction = 1'b0;
                    endcase

                    writeback_data = alu_result;
                    register_write = valid_instruction;
                end

                // I-type arithmetic and logical instructions.
                OP_IMM: begin
                    alu_src_a = register_data1;
                    alu_src_b = immediate;

                    case (funct3)
                        3'b000: alu_control = ALU_ADD;
                        3'b010: alu_control = ALU_SLT;
                        3'b011: alu_control = ALU_SLTU;
                        3'b100: alu_control = ALU_XOR;
                        3'b110: alu_control = ALU_OR;
                        3'b111: alu_control = ALU_AND;

                        // SLLI uses the five-bit shift amount.
                        3'b001: begin
                            alu_src_b = {27'b0, instruction[24:20]};
                            alu_control = ALU_SLL;

                            if (funct7 != 7'b0000000)
                                valid_instruction = 1'b0;
                        end

                        // SRLI and SRAI use different funct7 encodings.
                        3'b101: begin
                            alu_src_b = {27'b0, instruction[24:20]};

                            if (funct7 == 7'b0000000)
                                alu_control = ALU_SRL;
                            else if (funct7 == 7'b0100000)
                                alu_control = ALU_SRA;
                            else
                                valid_instruction = 1'b0;
                        end

                        default: valid_instruction = 1'b0;
                    endcase

                    writeback_data = alu_result;
                    register_write = valid_instruction;
                end

                // Load instructions.
                OP_LOAD: begin
                    memory_read = 1'b1;
                    memory_address = effective_address;
                    memory_funct3 = funct3;
                    writeback_data = memory_read_data;

                    case (funct3)
                        3'b000,
                        3'b001,
                        3'b010,
                        3'b100,
                        3'b101: begin
                            valid_instruction = 1'b1;
                            register_write = 1'b1;
                        end

                        default: valid_instruction = 1'b0;
                    endcase
                end

                // Store instructions.
                OP_STORE: begin
                    memory_write = 1'b1;
                    memory_address = effective_address;
                    memory_write_data = register_data2;
                    memory_funct3 = funct3;

                    case (funct3)
                        3'b000,
                        3'b001,
                        3'b010: valid_instruction = 1'b1;

                        default: valid_instruction = 1'b0;
                    endcase
                end

                // Conditional branch instructions.
                OP_BRANCH: begin
                    case (funct3)
                        3'b000: branch_taken =
                            (register_data1 == register_data2); // BEQ

                        3'b001: branch_taken =
                            (register_data1 != register_data2); // BNE

                        3'b100: branch_taken =
                            ($signed(register_data1) <
                             $signed(register_data2)); // BLT

                        3'b101: branch_taken =
                            ($signed(register_data1) >=
                             $signed(register_data2)); // BGE

                        3'b110: branch_taken =
                            (register_data1 < register_data2); // BLTU

                        3'b111: branch_taken =
                            (register_data1 >= register_data2); // BGEU

                        default: valid_instruction = 1'b0;
                    endcase

                    if (branch_taken)
                        next_pc = branch_target;
                end

                // Unconditional PC-relative jump.
                OP_JAL: begin
                    writeback_data = pc + 32'd4;
                    register_write = 1'b1;
                    next_pc = branch_target;
                end

                // Register-indirect jump.
                OP_JALR: begin
                    if (funct3 == 3'b000) begin
                        writeback_data = pc + 32'd4;
                        register_write = 1'b1;
                        next_pc = (register_data1 + immediate) &
                                  32'hFFFFFFFE;
                    end
                    else begin
                        valid_instruction = 1'b0;
                    end
                end

                // Load upper immediate.
                OP_LUI: begin
                    writeback_data = immediate;
                    register_write = 1'b1;
                end

                // Add upper immediate to the PC.
                OP_AUIPC: begin
                    writeback_data = pc + immediate;
                    register_write = 1'b1;
                end

                // FENCE and FENCE.I instructions.
                7'b0001111: begin
                    if (rd == 5'd0 && rs1 == 5'd0) begin
                        case (funct3)
                            // Standard FENCE requires fm = 0.
                            3'b000: begin
                                if (instruction[31:28] == 4'b0000) begin
                                    valid_instruction = 1'b1;
                                    next_pc = pc + 32'd4;
                                end
                                else begin
                                    valid_instruction = 1'b0;
                                end
                            end

                            // FENCE.I requires a zero immediate.
                            3'b001: begin
                                if (instruction[31:20] == 12'b0) begin
                                    valid_instruction = 1'b1;
                                    next_pc = pc + 32'd4;
                                end
                                else begin
                                    valid_instruction = 1'b0;
                                end
                            end

                            default: valid_instruction = 1'b0;
                        endcase
                    end
                    else begin
                        valid_instruction = 1'b0;
                    end
                end

                // ECALL and EBREAK instructions.
                OP_SYSTEM: begin
                    if (instruction == 32'h00000073)
                        valid_instruction = 1'b1; // ECALL
                    else if (instruction == 32'h00100073)
                        valid_instruction = 1'b1; // EBREAK
                    else
                        valid_instruction = 1'b0;
                end

                // Unsupported opcode.
                default: valid_instruction = 1'b0;
            endcase
        end

        // Suppress architectural side effects for invalid instructions,
        // active traps, and reset.
        if (!valid_instruction || trap || reset) begin
            register_write = 1'b0;
            memory_read = 1'b0;
            memory_write = 1'b0;
        end

        // Suppress load writeback when the memory reports a fault.
        // Keep the memory request active so the fault can be detected.
        if (memory_misaligned || memory_access_fault)
            register_write = 1'b0;

        // Suppress link-register updates for misaligned jump targets.
        if ((opcode == OP_JAL ||
             opcode == OP_JALR ||
             (opcode == OP_BRANCH && branch_taken)) &&
            (next_pc[1:0] != 2'b00))
            register_write = 1'b0;
    end

    // Update the PC and latch exception information.
    always @(posedge clk) begin
        if (reset) begin
            pc <= 32'b0;
            trap <= 1'b0;
            trap_cause <= 32'b0;
        end
        else if (!trap) begin

            // Instruction fetch exceptions.
            if (instruction_misaligned) begin
                trap <= 1'b1;
                trap_cause <= 32'd0;
            end
            else if (instruction_access_fault) begin
                trap <= 1'b1;
                trap_cause <= 32'd1;
            end

            // Illegal instruction exception.
            else if (!valid_instruction) begin
                trap <= 1'b1;
                trap_cause <= 32'd2;
            end

            // Load/store address misalignment exceptions.
            else if (memory_misaligned) begin
                trap <= 1'b1;

                if (opcode == OP_LOAD)
                    trap_cause <= 32'd4;
                else
                    trap_cause <= 32'd6;
            end

            // Load/store access fault exceptions.
            else if (memory_access_fault) begin
                trap <= 1'b1;

                if (opcode == OP_LOAD)
                    trap_cause <= 32'd5;
                else
                    trap_cause <= 32'd7;
            end

            // Instruction-address-misaligned exception for control transfers.
            else if ((opcode == OP_JAL ||
                      opcode == OP_JALR ||
                      (opcode == OP_BRANCH && branch_taken)) &&
                     (next_pc[1:0] != 2'b00)) begin
                trap <= 1'b1;
                trap_cause <= 32'd0;
            end

            // SYSTEM instruction exceptions.
            else if (opcode == OP_SYSTEM) begin
                trap <= 1'b1;

                if (instruction == 32'h00000073)
                    trap_cause <= 32'd11; // ECALL from machine mode
                else if (instruction == 32'h00100073)
                    trap_cause <= 32'd3;  // EBREAK
                else
                    trap_cause <= 32'd2;  // Illegal SYSTEM instruction
            end

            // Advance to the next instruction when no exception occurs.
            else begin
                pc <= next_pc;
            end
        end
    end

endmodule

