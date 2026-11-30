// Project : RISCV-I Single Cycle Processor
// Module  : Arithematic & Logic Unit Test Bench (ALU)
// Purpose : Verifies arithmetic, logical, comparison, and shift operations of the ALU

`timescale 1ns/1ps

module alu_tb;

    reg  [31:0] src_a;
    reg  [31:0] src_b;
    reg  [3:0]  alu_control;

    wire [31:0] result;

    integer errors;
    integer tests;

    // DUT 
    alu dut (
        .src_a(src_a),
        .src_b(src_b),
        .alu_control(alu_control),
        .result(result)
    );

    // Apply inputs and compare DUT output with expected result
    task check_result;
        input [3:0]  control;
        input [31:0] a;
        input [31:0] b;
        input [31:0] expected;

        begin
            alu_control = control;
            src_a = a;
            src_b = b;

            #10;
            tests = tests + 1;

            if (result !== expected) begin
                $display("FAIL: CTRL=%0d A=%h B=%h EXPECTED=%h ACTUAL=%h",control, a, b, expected, result);
                errors = errors + 1;
            end
            else begin
                $display("PASS: CTRL=%0d RESULT=%h",control, result);
            end
        end
    endtask

    initial begin
        errors = 0;
        tests  = 0;

        src_a = 0;
        src_b = 0;
        alu_control = 0;

        #10;
        $display("\n--- ADD TESTS ---");					             // 1. ADD - Addition
        check_result(4'd0, 32'd10, 32'd5, 32'd15);
        check_result(4'd0, 32'hFFFFFFFF, 32'd1, 32'h00000000);
        check_result(4'd0, 32'h7FFFFFFF, 32'd1, 32'h80000000);
        check_result(4'd0, 32'h80000000, 32'h80000000, 32'h00000000);
 
        $display("\n--- SUB TESTS ---");					             // 2. SUB - Subtraction	
        check_result(4'd1, 32'd10, 32'd5, 32'd5);
        check_result(4'd1, 32'd5, 32'd10, 32'hFFFFFFFB);
        check_result(4'd1, 32'd0, 32'd1, 32'hFFFFFFFF);
        check_result(4'd1, 32'h80000000, 32'd1, 32'h7FFFFFFF);
        
        $display("\n--- SLL TESTS ---");					             // 3. SLL - Shift Left Logical
        check_result(4'd2, 32'd1, 32'd0, 32'd1);
        check_result(4'd2, 32'd1, 32'd1, 32'd2);
        check_result(4'd2, 32'd1, 32'd31, 32'h80000000);
        check_result(4'd2, 32'hFFFFFFFF, 32'd4, 32'hFFFFFFF0);
        check_result(4'd2, 32'd1, 32'h00000021, 32'd2);

        $display("\n--- SLT TESTS ---");					                // 4. SLT - Signed comparison
        check_result(4'd3, 32'hFFFFFFFF, 32'd1, 32'd1);
        check_result(4'd3, 32'd1, 32'hFFFFFFFF, 32'd0);
        check_result(4'd3, 32'h80000000, 32'd1, 32'd1);
        check_result(4'd3, 32'h7FFFFFFF, 32'h80000000, 32'd0);
        check_result(4'd3, 32'd5, 32'd5, 32'd0);

        $display("\n--- SLTU TESTS ---");					               // 5. SLTU - Unsigned comparison
        check_result(4'd4, 32'hFFFFFFFF, 32'd1, 32'd0);
        check_result(4'd4, 32'd1, 32'hFFFFFFFF, 32'd1);
        check_result(4'd4, 32'd0, 32'hFFFFFFFF, 32'd1);
        check_result(4'd4, 32'h80000000, 32'h7FFFFFFF, 32'd0);
        check_result(4'd4, 32'd5, 32'd5, 32'd0);

        $display("\n--- XOR TESTS ---");					                 // 6. XOR - Bitwise XOR
        check_result(4'd5, 32'hAAAAAAAA, 32'hFFFFFFFF, 32'h55555555);
        check_result(4'd5, 32'h12345678, 32'h12345678, 32'd0);
        check_result(4'd5, 32'd0, 32'hFFFFFFFF, 32'hFFFFFFFF);
        
        $display("\n--- SRL TESTS ---");					                 // 7. SRL - Logical right shift
        check_result(4'd6, 32'h80000000, 32'd0, 32'h80000000);
        check_result(4'd6, 32'h80000000, 32'd1, 32'h40000000);
        check_result(4'd6, 32'h80000000, 32'd31, 32'd1);
        check_result(4'd6, 32'hFFFFFFFF, 32'd4, 32'h0FFFFFFF);
        check_result(4'd6, 32'd1, 32'd31, 32'd0);
	
        $display("\n--- SRA TESTS ---");					                 // 8. SRA - Arithmetic right shift
        check_result(4'd7, 32'h80000000, 32'd0, 32'h80000000);
        check_result(4'd7, 32'h80000000, 32'd1, 32'hC0000000);
        check_result(4'd7, 32'h80000000, 32'd31, 32'hFFFFFFFF);
        check_result(4'd7, 32'h7FFFFFFF, 32'd31, 32'd0);
        check_result(4'd7, 32'hFFFFFFFF, 32'd4, 32'hFFFFFFFF);

        $display("\n --- OR TESTS ---");			 		                 // 9. OR - Bitwise OR
        check_result(4'd8, 32'h0F0F0000, 32'h0000FFFF, 32'h0F0FFFFF);
        check_result(4'd8, 32'd0, 32'hFFFFFFFF, 32'hFFFFFFFF);
        check_result(4'd8, 32'hAAAAAAAA, 32'h55555555, 32'hFFFFFFFF);

        $display("\n --- AND TESTS ---");					                    // 10. AND - Bitwise AND
        check_result(4'd9, 32'h0F0FFFFF, 32'h00FF00FF, 32'h000F00FF);
        check_result(4'd9, 32'hFFFFFFFF, 32'h12345678, 32'h12345678);
        check_result(4'd9, 32'hAAAAAAAA, 32'h55555555, 32'd0);
	
        $display("\n--- DEFAULT CONTROL TEST ---");				                // 11. Invalid ALU control values
        check_result(4'd10, 32'hFFFFFFFF, 32'hFFFFFFFF, 32'd0);
        check_result(4'd15, 32'h12345678, 32'h87654321, 32'd0);

        $display("ALU Module Test Results");					                 // Conclusion
        $display("---------------------------");
        $display("Total tests : %0d", tests);
        $display("Passed      : %0d", tests - errors);
        $display("Failed      : %0d", errors);

        if (errors == 0)
            $display("ALU Test Passed");
        else
            $display("ALU Test Failed");
        $finish;
    end
endmodule

