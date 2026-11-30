// Project : RISCV-I Single Cycle Processor
// Module  : RV32I Architecture Test Bench
// Purpose : Verifies integrated processor behaviour across representative RV32I instruction sequences.	

`timescale 1ns/1ps

module rv32i_architecture_tb;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire debug_trap;
    wire [31:0] debug_trap_cause;

    integer errors;

    //DUT
    top dut (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_trap(debug_trap),
        .debug_trap_cause(debug_trap_cause)
    );

    // 10 ns clock period
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Check the contents of a processor register
    task check_register;
        input [4:0] reg_num;
        input [31:0] expected;
        input [8*30:1] test_name;
        begin
            if (dut.processor.register_file_inst.registers[reg_num] === expected) begin
                $display("PASS: %0s | x%0d = %h", test_name, reg_num, dut.processor.register_file_inst.registers[reg_num]);
            end
            else begin
                $display("FAIL: %0s | x%0d | Expected=%h Actual=%h", test_name, reg_num, expected, dut.processor.register_file_inst.registers[reg_num]);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        errors = 0;
        reset = 1'b1;

        #1;

        // Initialize data memory for load tests
        dut.data_memory_inst.memory[32] = 8'h80;
        dut.data_memory_inst.memory[33] = 8'hFF;
        dut.data_memory_inst.memory[34] = 8'h34;
        dut.data_memory_inst.memory[35] = 8'h12;
        dut.data_memory_inst.memory[36] = 8'h78;
        dut.data_memory_inst.memory[37] = 8'h56;
        dut.data_memory_inst.memory[38] = 8'h34;
        dut.data_memory_inst.memory[39] = 8'h12;

        // RV32I test program

        // Loads targeting x0
        dut.instruction_memory_inst.memory[0]  = 32'h02000093; // ADDI x1,x0,32
        dut.instruction_memory_inst.memory[1]  = 32'h00008003; // LB x0,0(x1)
        dut.instruction_memory_inst.memory[2]  = 32'h00209003; // LH x0,2(x1)
        dut.instruction_memory_inst.memory[3]  = 32'h0040A003; // LW x0,4(x1)
        dut.instruction_memory_inst.memory[4]  = 32'h0010C003; // LBU x0,1(x1)
        dut.instruction_memory_inst.memory[5]  = 32'h0020D003; // LHU x0,2(x1)

        dut.instruction_memory_inst.memory[6]  = 32'h00900113; // ADDI x2,x0,9

        // Negative branch test
        dut.instruction_memory_inst.memory[7]  = 32'h00200293; // ADDI x5,x0,2
        dut.instruction_memory_inst.memory[8]  = 32'hFFF28293; // ADDI x5,x5,-1
        dut.instruction_memory_inst.memory[9]  = 32'hFE029EE3; // BNE x5,x0,-4
        dut.instruction_memory_inst.memory[10] = 32'h00600313; // ADDI x6,x0,6

        // Initialize comparison register
        dut.instruction_memory_inst.memory[11] = 32'h00100213; // ADDI x4,x0,1

        // Negative JAL test
        dut.instruction_memory_inst.memory[12] = 32'h00138393; // ADDI x7,x7,1
        dut.instruction_memory_inst.memory[13] = 32'h00439463; // BNE x7,x4,+8
        dut.instruction_memory_inst.memory[14] = 32'hFF9FF46F; // JAL x8,-8
        dut.instruction_memory_inst.memory[15] = 32'h00900493; // ADDI x9,x0,9
        dut.instruction_memory_inst.memory[16] = 32'h0000006F; // JAL x0,0

        // Apply reset for three clock cycles
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

        // Allow the complete program to execute
        repeat (30) @(posedge clk);
        #1;

        // Verification results
        $display("");
        $display(" --- RV32I ARCHITECTURE VERIFICATION ---");
        $display("-------------------------------------------");

        // Load-to-x0 checks
        check_register(0, 32'h00000000, "x0 remains zero");
        check_register(1, 32'h00000020, "Load base address");
        check_register(2, 32'h00000009, "Execution after loads");

        // Negative branch checks
        check_register(5, 32'h00000000, "Negative branch loop");
        check_register(6, 32'h00000006, "Branch continuation");

        // Negative JAL checks
        check_register(4, 32'h00000001, "JAL comparison register");
        check_register(7, 32'h00000002, "JAL backward execution");
        check_register(8, 32'h0000003C, "JAL return address");
        check_register(9, 32'h00000009, "Execution after JAL");

        // Check processor trap status
        if (debug_trap == 1'b0) begin
            $display("PASS: No Processor Trap Detected.");
        end
        else begin
            $display("FAIL: Processor Trap | Cause=%h", debug_trap_cause);
            errors = errors + 1;
        end

        // Check final program counter
        if (debug_pc == 32'd64) begin
            $display("PASS: Final PC = %h", debug_pc);
        end
        else begin
            $display("FAIL: Final PC | Expected=00000040 Actual=%h", debug_pc);
            errors = errors + 1;
        end

        // Test summary
        $display("");
        $display("----------------------------------------------");

        if (errors == 0)
            $display("RV32I Architecture Test Passed");
        else
            $display("RV32I Architecture Test Failed : %0d errors",  errors);
        $finish;
    end

endmodule

