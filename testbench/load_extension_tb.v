// Project : RISCV-I Single Cycle Processor
// Module  : Load Extension Test Bench
// Purpose : Verifies signed and unsigned byte and halfword load extension.

`timescale 1ns/1ps

module load_extension_tb;

    reg clk;
    reg mem_read;
    reg mem_write;

    reg [31:0] address;
    reg [31:0] write_data;
    reg [2:0] funct3;

    wire [31:0] read_data;
    wire misaligned_fault;
    wire access_fault;

    integer errors;

    // Data memory instance.
    data_memory #(
        .BYTES(256)
    ) dut (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(address),
        .write_data(write_data),
        .funct3(funct3),
        .read_data(read_data),
        .misaligned_fault(misaligned_fault),
        .access_fault(access_fault)
    );

    // Generate a 10 ns clock.
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Check load data and fault outputs.
    task check_load;
        input [31:0] test_address;
        input [2:0] test_funct3;
        input [31:0] expected_value;
        input [8*32:1] test_name;

        begin
            mem_read  = 1'b1;
            mem_write = 1'b0;
            address   = test_address;
            funct3    = test_funct3;

            #1;

            if (read_data === expected_value &&
                misaligned_fault === 1'b0 &&
                access_fault === 1'b0) begin

                $display("PASS: %0s | Address = %h | Data = %h", test_name, test_address, read_data);
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("      Expected data = %h", expected_value);
                $display("      Actual data   = %h", read_data);
                $display("      Misaligned    = %b", misaligned_fault);
                $display("      Access fault  = %b", access_fault);

                errors = errors + 1;
            end

            mem_read = 1'b0;
            #1;
        end
    endtask

    // Check an individual memory byte.
    task check_byte;
        input [31:0] test_address;
        input [7:0] expected_value;
        input [8*32:1] test_name;

        begin
            if (dut.memory[test_address] === expected_value) begin
                $display("PASS: %0s | Memory[%0d] = %h", test_name, test_address, dut.memory[test_address]);
            end
            else begin
                $display("FAIL: %0s | Memory[%0d]", test_name, test_address);                         
                $display(" Expected = %h | Actual = %h", expected_value, dut.memory[test_address]);
                errors = errors + 1;
            end
        end
    endtask

    // Apply a store operation at the next rising clock edge.
    task perform_store;
        input [31:0] test_address;
        input [2:0] test_funct3;
        input [31:0] test_data;

        begin
            @(negedge clk);

            address    = test_address;
            funct3     = test_funct3;
            write_data = test_data;
            mem_read   = 1'b0;
            mem_write  = 1'b1;

            @(posedge clk);
            #1;

            mem_write = 1'b0;
            #1;
        end
    endtask

    // Main test sequence.
    initial begin
        errors     = 0;
        mem_read   = 1'b0;
        mem_write  = 1'b0;
        address    = 32'b0;
        write_data = 32'b0;
        funct3     = 3'b000;

        // Allow memory initialization to complete.
        #2;

        // Initialize test data for load operations.
        dut.memory[64] = 8'h80;
        dut.memory[65] = 8'h7F;

        dut.memory[66] = 8'h01;
        dut.memory[67] = 8'h80;

        dut.memory[68] = 8'hFF;
        dut.memory[69] = 8'h7F;

        dut.memory[70] = 8'hFF;

        dut.memory[72] = 8'hFF;
        dut.memory[73] = 8'hFF;

        // Initialize neighboring bytes for store tests.
        dut.memory[80] = 8'h11;
        dut.memory[81] = 8'h22;
        dut.memory[82] = 8'h33;
        dut.memory[83] = 8'h44;

        $display(" --- RV32I Load Extension & Store Test ---");
        // Test LB sign extension.
        $display("\nTEST 1: LB SIGN EXTENSION");

        check_load(32'd64, 3'b000, 32'hFFFFFF80, "LB negative byte 0x80");                  
        check_load(32'd65, 3'b000, 32'h0000007F, "LB positive byte 0x7F");                   

        // Test LH sign extension.
        $display("\nTEST 2: LH SIGN EXTENSION");
        check_load(32'd66, 3'b001, 32'hFFFF8001, "LH negative halfword 0x8001");
        check_load(32'd68, 3'b001, 32'h00007FFF, "LH positive halfword 0x7FFF");

        // Test LBU zero extension.
        $display("\nTEST 3: LBU ZERO EXTENSION");
        check_load(32'd70, 3'b100, 32'h000000FF, "LBU byte 0xFF");
                   
        // Test LHU zero extension.
        $display("\nTEST 4: LHU ZERO EXTENSION");

        check_load(32'd72, 3'b101, 32'h0000FFFF, "LHU halfword 0xFFFF");

        // Test SB and verify neighboring bytes are unchanged.
        $display("\nTEST 5: SB BYTE PRESERVATION");

        perform_store(32'd81, 3'b000, 32'h000000AA);

        check_byte(80, 8'h11, "SB previous byte preserved");
        check_byte(81, 8'hAA, "SB target byte updated");
        check_byte(82, 8'h33, "SB next byte preserved");
        check_byte(83, 8'h44, "SB next word byte preserved");

        // Test SH and verify neighboring bytes are unchanged.
        $display("\nTEST 6: SH BYTE PRESERVATION");

        perform_store(32'd82, 3'b001, 32'h0000BEEF);

        check_byte(80, 8'h11, "SH first neighboring byte");
        check_byte(81, 8'hAA, "SH second neighboring byte");
        check_byte(82, 8'hEF, "SH lower byte");
        check_byte(83, 8'hBE, "SH upper byte");

        // Verify stored data through signed and unsigned loads.
        $display("\nTEST 7: STORE AND LOAD READBACK");

        check_load(32'd82, 3'b001, 32'hFFFFBEEF, "LH after SH");
        check_load(32'd82, 3'b101, 32'h0000BEEF, "LHU after SH");

        // Report final test status.
 
        $display(" \n --- Load Extension Test Results ---");
       
        if (errors == 0)
            $display("Load Extension Test Passed");
        else begin
            $display("LOAD Extension Test Failed");
            $display("Total errors = %0d", errors);
        end

        $finish;
    end
endmodule

