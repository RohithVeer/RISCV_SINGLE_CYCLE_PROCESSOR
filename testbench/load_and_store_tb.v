// Project : RISCV-I Single Cycle Processor
// Module  : Load/Store Test Bench
// Purpose : Verifies memory read and write operations for supported load and store instructions.

`timescale 1ns/1ps

module load_store_tb;

reg clk;
    reg reset;

wire [31:0] debug_pc;
    wire debug_trap;
    wire [31:0] debug_trap_cause;

    integer errors;

// Processor top-level instance.
    top dut (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_trap(debug_trap),
        .debug_trap_cause(debug_trap_cause)
    );

// Generate a 10 ns clock.
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

// Check the value written to a register.
    task check_register;
        input [4:0] register_number;
        input [31:0] expected_value;
        input [8*20:1] instruction_name;

begin
            if (dut.processor.register_file_inst.registers[register_number] === expected_value) begin                
		$display("PASS: %0s | x%0d = %h", instruction_name, register_number, dut.processor.register_file_inst.registers[register_number]);
            end
            else begin
                $display("FAIL: %0s | x%0d | Expected = %h | Actual = %h", instruction_name, register_number, expected_value, dut.processor.register_file_inst.registers[register_number]);                         
errors = errors + 1;
            end
        end
    endtask

// Check an individual data memory byte.
    task check_memory_byte;
        input [31:0] address;
        input [7:0] expected_value;

begin
            if (dut.data_memory_inst.memory[address] === expected_value) begin
                $display("PASS: Memory[%0d] = %h", address, dut.data_memory_inst.memory[address]);                         
            end
            else begin
                $display("FAIL: Memory[%0d] | Expected = %h | Actual = %h", address, expected_value, dut.data_memory_inst.memory[address]);
errors = errors + 1;
            end
        end
    endtask

// Main processor test sequence.
    initial begin
        errors = 0;
        reset  = 1'b1;

        #1;

        // Load the test program into instruction memory.

// Initialize source registers.
        dut.instruction_memory_inst.memory[0] = 32'h04000093; // ADDI x1,x0,64
        dut.instruction_memory_inst.memory[1] = 32'hF8000113; // ADDI x2,x0,-128
        dut.instruction_memory_inst.memory[2] = 32'h000081B7; // LUI x3,0x8
        dut.instruction_memory_inst.memory[3] = 32'h00118193; // ADDI x3,x3,1
        dut.instruction_memory_inst.memory[4] = 32'h12345237; // LUI x4,0x12345
        dut.instruction_memory_inst.memory[5] = 32'h67820213; // ADDI x4,x4,0x678

// Store byte, halfword, and word values.
        dut.instruction_memory_inst.memory[6] = 32'h00208023; // SB x2,0(x1)
        dut.instruction_memory_inst.memory[7] = 32'h00309123; // SH x3,2(x1)
        dut.instruction_memory_inst.memory[8] = 32'h0040A223; // SW x4,4(x1)

// Load signed and unsigned values.
        dut.instruction_memory_inst.memory[9]  = 32'h00008283; // LB x5,0(x1)
        dut.instruction_memory_inst.memory[10] = 32'h0000C303; // LBU x6,0(x1)
        dut.instruction_memory_inst.memory[11] = 32'h00209383; // LH x7,2(x1)
        dut.instruction_memory_inst.memory[12] = 32'h0020D403; // LHU x8,2(x1)
        dut.instruction_memory_inst.memory[13] = 32'h0040A483; // LW x9,4(x1)

// Stop execution with an infinite loop.
        dut.instruction_memory_inst.memory[14] = 32'h0000006F; // JAL x0,0

// Release reset and allow the program to execute.
        repeat (3) @(posedge clk);
        #1 reset = 1'b0;

repeat (22) @(posedge clk);
        #1;

$display("");
        $display(" --- RV32I Load / Store Test ---");

// Verify source register values.
        check_register(1, 32'h00000040, "Base address");
        check_register(2, 32'hFFFFFF80, "Store byte data");
        check_register(3, 32'h00008001, "Store halfword data");
        check_register(4, 32'h12345678, "Store word data");

// Verify load results.
        check_register(5, 32'hFFFFFF80, "LB signed");
        check_register(6, 32'h00000080, "LBU unsigned");
        check_register(7, 32'hFFFF8001, "LH signed");
        check_register(8, 32'h00008001, "LHU unsigned");
        check_register(9, 32'h12345678, "LW word");

// Verify little-endian memory byte ordering.
        $display("");
        $display("MEMORY BYTE VERIFICATION");

check_memory_byte(32'h40, 8'h80);
        check_memory_byte(32'h41, 8'h00);

check_memory_byte(32'h42, 8'h01);
        check_memory_byte(32'h43, 8'h80);

check_memory_byte(32'h44, 8'h78);
        check_memory_byte(32'h45, 8'h56);
        check_memory_byte(32'h46, 8'h34);
        check_memory_byte(32'h47, 8'h12);

// Verify that no processor trap occurred.
        if (debug_trap == 1'b0)
            $display("PASS: No Processor Trap Detected");
        else begin
            $display("FAIL: Processor Trap Detected. Cause = %h", debug_trap_cause);                    
errors = errors + 1;
        end

// Report final test status.
        $display("");
        $display("-------------------------------------------");

if (errors == 0)
            $display("Load / Store Tests Passed");
        else
            $display("LLoad / Store Tests Failed : %0d errors", errors);
$finish;
    end

endmodule
