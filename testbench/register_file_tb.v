// Project : RISCV-I Single Cycle Processor
// Module  : Register File Testbench
// Purpose : Verifies register read/write operations, reset behaviour, and x0 protection.

`timescale 1ns/1ps

module register_file_tb;

    reg clk;
    reg reset;
    reg reg_write;

    reg [4:0] rs1, rs2, rd;
    reg [31:0] write_data;

    wire [31:0] read_data1, read_data2;

    integer errors;
    integer i;

    // DUT 
    register_file dut (
        .clk(clk),
        .reset(reset),
        .reg_write(reg_write),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(write_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    // 10 ns clock generation
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Read and compare the selected register value
    task check_register;
        input [4:0] register_number;
        input [31:0] expected_value;
        input [8*32:1] test_name;

        begin
            rs1 = register_number;
            #1;

            if (read_data1 === expected_value)
                $display("PASS: %0s | x%0d = %h", test_name, register_number, read_data1);                         
            else begin
                $display("FAIL: %0s | x%0d | Expected = %h | Actual = %h", test_name, register_number, expected_value, read_data1);    
                errors = errors + 1;
            end
        end
    endtask

    // Write data into the selected register on the rising clock edge
    task write_register;
        input [4:0] register_number;
        input [31:0] value;

        begin
            @(negedge clk);
            rd = register_number;
            write_data = value;
            reg_write = 1'b1;

            @(posedge clk);
            #1;
            reg_write = 1'b0;
        end
    endtask

    // Main test sequence
    initial begin
        errors = 0;

        reset = 1'b1;
        reg_write = 1'b0;
        rs1 = 5'd0;
        rs2 = 5'd0;
        rd = 5'd0;
        write_data = 32'b0;

        // TEST 1: Synchronous reset
        $display("\n --- TEST 1: REGISTER FILE RESET ---");

        repeat (2) @(posedge clk);
        #1;
        reset = 1'b0;

        // Verify that all 32 registers are cleared
        for (i = 0; i < 32; i = i + 1) begin
            rs1 = i;
            #1;

            if (read_data1 === 32'b0)
                $display("PASS: Reset x%0d = 00000000", i);
            else begin
                $display("FAIL: Reset x%0d | Actual = %h", i, read_data1);
                errors = errors + 1;
            end
        end

        // TEST 2: x0 always reads zero and ignores writes
        $display("\n --- TEST 2: x0 ZERO REGISTER ---");

        write_register(5'd0, 32'hFFFFFFFF);
        check_register(5'd0, 32'h00000000, "x0 write ignored");

        // TEST 3: Write data into registers x1 to x31
        $display("\n --- TEST 3: WRITE x1 TO x31 ---");

        for (i = 1; i < 32; i = i + 1)
            write_register(i, 32'hA5000000 | i);

        // TEST 4: Verify register contents
        $display("\n --- TEST 4: READ x1 TO x31 ---");

        for (i = 1; i < 32; i = i + 1)
            check_register(i, 32'hA5000000 | i, "Register readback");

        // TEST 5: Verify both asynchronous read ports
        $display("\n --- TEST 5: DUAL READ PORT ---");

        rs1 = 5'd5;
        rs2 = 5'd10;
        #1;

        if (read_data1 === 32'hA5000005 && read_data2 === 32'hA500000A) begin
            $display("PASS: Read port 1 | x5  = %h", read_data1);
            $display("PASS: Read port 2 | x10 = %h", read_data2);
        end
        else begin
            $display("FAIL: Dual read port");
            $display("Port 1 = %h | Port 2 = %h", read_data1, read_data2);
            errors = errors + 1;
        end

        // TEST 6: Verify write enable control
        $display("\n --- TEST 6: WRITE ENABLE DISABLED ---");

        @(negedge clk);
        rd = 5'd5;
        write_data = 32'hFFFFFFFF;
        reg_write = 1'b0;

        @(posedge clk);
        #1;

        check_register(5'd5, 32'hA5000005, "Write disabled");

        // TEST 7: Verify reset after register writes
        $display("\n --- TEST 7: RESET AFTER WRITES ---");

        @(negedge clk);
        reset = 1'b1;

        @(posedge clk);
        #1;
        reset = 1'b0;

        // Check selected registers after reset
        check_register(5'd1,  32'h00000000, "Reset x1");
        check_register(5'd5,  32'h00000000, "Reset x5");
        check_register(5'd10, 32'h00000000, "Reset x10");
        check_register(5'd31, 32'h00000000, "Reset x31");

        // Final test summary
        $display(" --- REGISTER FILE TEST RESULTS ---");

        if (errors == 0)
            $display("Register File Test Passed");
        else begin
            $display("Register File Test Failed");
            $display("Total errors = %0d", errors);
        end
        $finish;
    end
    
endmodule

