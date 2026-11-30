// Project : RISCV-I Single Cycle Processor
// Module  : Immediate Generator Testbench
// Purpose : Verifies immediate extraction and sign extension for all supported instruction formats

`timescale 1ns/1ps

module imm_gen_tb;

    reg  [31:0] instruction;
    wire [31:0] immediate;

    integer errors;
    integer tests;

    // DUT 
    imm_gen dut ( .instruction(instruction), .immediate(immediate));
    //---------------------------------------------------
    // Instruction Encoding Functions
    // Generate instructions with the required immediate
    // fields and opcode for each RISC-V format.
    //---------------------------------------------------

    // I-type: 12-bit immediate
    function [31:0] make_i_type;
        input [31:0] imm;
        begin
            make_i_type = { imm[11:0], 5'd0, 3'b000, 5'd1, 7'b0010011};                        
        end
    endfunction

    // S-type: Split 12-bit immediate
    function [31:0] make_s_type;
        input [31:0] imm;
        begin
            make_s_type = { imm[11:5], 5'd0, 5'd0, 3'b010, imm[4:0], 7'b0100011};                
        end
    endfunction

    // B-type: 13-bit branch offset (LSB is zero)
    function [31:0] make_b_type;
        input [31:0] imm;
        begin
            make_b_type = {
                imm[12], imm[10:5], 5'd0, 5'd0, 3'b000, imm[4:1], imm[11], 7'b1100011};                           
        end
    endfunction

    // U-type: Upper 20-bit immediate
    function [31:0] make_u_type;
        input [31:0] imm;
        begin
            make_u_type = { imm[31:12], 5'd1, 7'b0110111};               
        end
    endfunction

    // J-type: 21-bit jump offset (LSB is zero)
    function [31:0] make_j_type;
        input [31:0] imm;
        begin
            make_j_type = { imm[20], imm[10:1], imm[11], imm[19:12], 5'd1, 7'b1101111};                           
        end
    endfunction

    //---------------------------------------------------
    // Result Checking Task
    // Applies an instruction and compares the generated
    // immediate against the expected reference value.
    //---------------------------------------------------

    task check_result;
        input [31:0] inst;
        input [31:0] expected;

        begin
            instruction = inst;
            #10;

            tests = tests + 1;

            if (immediate !== expected) begin
                $display( "FAIL: instruction=%h expected=%h actual=%h", inst, expected, immediate);                                        
                errors = errors + 1;
            end
            else begin
                $display( "PASS: instruction=%h immediate=%h", inst, immediate);                            
            end
        end
    endtask

      // --- Main Test Sequence ---
    initial begin
        errors = 0;
        tests  = 0;
        instruction = 32'b0;

        #10;

        // 1. I-type: Positive and negative immediates
        $display("\n--- I-TYPE TEST ---");
        check_result(make_i_type(32'd0),        32'h00000000);
        check_result(make_i_type(32'd1),        32'h00000001);
        check_result(make_i_type(32'd2047),     32'h000007FF);
        check_result(make_i_type(32'hFFFFFFFE), 32'hFFFFFFFE);
        check_result(make_i_type(32'hFFFFFFFF), 32'hFFFFFFFF);
        check_result(make_i_type(32'hFFFFF800), 32'hFFFFF800);

        // 2. S-type: Store immediate reconstruction
        $display("\n --- S-TYPE TEST ---");
        check_result(make_s_type(32'd0),        32'h00000000);
        check_result(make_s_type(32'd1),        32'h00000001);
        check_result(make_s_type(32'd2047),     32'h000007FF);
        check_result(make_s_type(32'hFFFFFFFE), 32'hFFFFFFFE);
        check_result(make_s_type(32'hFFFFFFFF), 32'hFFFFFFFF);
        check_result(make_s_type(32'hFFFFF800), 32'hFFFFF800);

        // 3. B-type: Branch offset reconstruction
        $display("\n --- B-TYPE TEST ---");
        check_result(make_b_type(32'd0),        32'h00000000);
        check_result(make_b_type(32'd2),        32'h00000002);
        check_result(make_b_type(32'd4094),     32'h00000FFE);
        check_result(make_b_type(32'hFFFFFFFE), 32'hFFFFFFFE);
        check_result(make_b_type(32'hFFFFF002), 32'hFFFFF002);
        check_result(make_b_type(32'hFFFFF000), 32'hFFFFF000);

        // 4. U-type: Upper immediate extraction
        $display("\n ---U-TYPE TEST ---");
        check_result(make_u_type(32'h00000000), 32'h00000000);
        check_result(make_u_type(32'h12345000), 32'h12345000);
        check_result(make_u_type(32'hFFFFF000), 32'hFFFFF000);
        check_result(make_u_type(32'h80000000), 32'h80000000);
        check_result(make_u_type(32'h7FFFF000), 32'h7FFFF000);

        // 5. J-type: Jump offset reconstruction
        $display("\n --- J-TYPE TEST ---");
        check_result(make_j_type(32'd0),        32'h00000000);
        check_result(make_j_type(32'd2),        32'h00000002);
        check_result(make_j_type(32'd1048574),  32'h000FFFFE);
        check_result(make_j_type(32'hFFFFFFFE), 32'hFFFFFFFE);
        check_result(make_j_type(32'hFFF00000), 32'hFFF00000);
        check_result(make_j_type(32'hFFF80000), 32'hFFF80000);

        // 6. AUIPC: Alternate U-type opcode
        $display("\n --- AUIPC TEST ---");
        check_result( {20'hABCDE, 5'd1, 7'b0010111}, 32'hABCDE000);            

        // 7. LOAD: I-type immediate opcode
        $display("\n --- LOAD TEST ---");
        check_result( {12'hFFF, 5'd0, 3'b010, 5'd1, 7'b0000011}, 32'hFFFFFFFF);           

        // 8. JALR: I-type immediate opcode
        $display("\n --- JALR TEST ---");
        check_result( {12'h800, 5'd0, 3'b000, 5'd1, 7'b1100111}, 32'hFFFFF800);
      
        // 9. Unsupported opcode
        $display("\n --- DEFAULT OPCODE TEST ---");
        check_result(32'h0000007F, 32'h00000000);

       // Immediate Generator Test Results
        $display("\n  Immediate Generator Test Result");
        $display("---------------------------------");
        $display("Total tests : %0d", tests);
        $display("Passed      : %0d", tests - errors);
        $display("Failed      : %0d", errors);

        if (errors == 0)
            $display("\nImmediate Generator Test Passed");
        else
            $display("\nImmediate Generator Test Failed");
        $finish;
    end
endmodule

