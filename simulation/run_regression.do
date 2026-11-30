# RV32I SINGLE-CYCLE PROCESSOR - QuestaSim 10.7c regression
# Run from the project directory: do run_regression.do

catch {quit -sim}
if {[file exists work]} {
    vdel -lib work -all
}
vlib work
file mkdir regression_reports

# RTL SOURCE FILES
# -------------------------------------------------

set rtl_files {
    alu.v
    imm_gen.v
    register_file.v
    instruction_memory.v
    data_memory.v
    data_path.v
    top.v
}

# TESTBENCH SOURCE FILES
# -------------------------------------------------

set tb_files {
    alu_tb.v
    imm_gen_tb.v
    register_file_tb.v
    top_tb.v
    r_type_tb.v
    i_type_tb.v
    b_type_tb.v
    j_u_type.v
    jalr_tb.v
    load_and_store_tb.v
    load_extension_tb.v
    memory_boundary_tb.v
    memory_exception_tb.v
    illegal_instruction_tb.v
    system_instruction_tb.v
    instruction_fetch_exception_tb.v
    control_fetch_instruction.v
    fence_instruction_tb.v
    slti_sltu_tb.v
    hint_instruction_tb.v
    rv32i_architecture_tb.v
}

# Module names, not source filenames.
set tests {
    alu_tb
    imm_gen_tb
    register_file_tb
    r_type_tb
    i_type_tb
    b_type_tb
    j_u_type_tb
    jalr_tb
    load_store_tb
    load_extension_tb
    memory_boundary_tb
    memory_exception_tb
    illegal_instruction_tb
    system_instruction_tb
    instruction_fetch_exception_tb
    control_transfer_exception_tb
    fence_instruction_tb
    slti_sltiu_tb
    hint_instruction_tb
    rv32i_architecture_tb
    top_tb
}

# COMPILE RTL
# -------------------------------------------------

puts "\n --- COMPILING RTL ---"
transcript file regression_reports/compile.log

set compile_failed 0

foreach source $rtl_files {
    puts "Compiling RTL: $source"

    if {[catch {vlog -reportprogress 300 $source} msg]} {
        puts "RTL COMPILE ERROR in $source: $msg"
        set compile_failed 1
        break
    }
}

transcript file ""

if {$compile_failed} {
    error "RTL compilation failed. See regression_reports/compile.log"
}

# COMPILE TESTBENCHES
# -------------------------------------------------

puts "\n --- COMPILING TESTBENCHES ---"
transcript file regression_reports/testbench_compile.log

set compile_failed 0

foreach source $tb_files {
    puts "Compiling testbench: $source"

    if {[catch {vlog -reportprogress 300 $source} msg]} {
        puts "TESTBENCH COMPILE ERROR in $source: $msg"
        set compile_failed 1
        break
    }
}

transcript file ""

if {$compile_failed} {
    error "Testbench compilation failed. See regression_reports/testbench_compile.log"
}

# CHECK TEST MODULES
# -------------------------------------------------

puts "\n --- CHECKING TEST MODULES --- "

set missing {}

foreach test_name $tests {
    if {[catch {vdir -lib work $test_name}]} {
        lappend missing $test_name
    }
}

if {[llength $missing] > 0} {
    puts "Missing modules: $missing"
    error "Test module names do not match compiled Verilog module declarations."
}

# REGRESSION COUNTERS
# -------------------------------------------------

set total_tests 0
set passed_tests 0
set failed_tests 0
set inconclusive_tests 0

set failed_list {}
set inconclusive_list {}

# RUN INDIVIDUAL TESTBENCH
# -------------------------------------------------

proc run_test {test_name} {

    global total_tests passed_tests failed_tests inconclusive_tests
    global failed_list inconclusive_list

    incr total_tests

    set log_file "regression_reports/${test_name}.log"

    set load_failed 0
    set run_failed 0
    set load_error ""
    set run_error ""

    puts "\n --- RUNNING $test_name ---"

    transcript file $log_file

    # Load testbench.
    if {[catch {vsim work.$test_name} load_error]} {
        puts "SIMULATION LOAD ERROR: $load_error"
        set load_failed 1
    }

    # Run simulation.
    # Questa may return a catch result when $finish is executed.
    # Therefore, inspect the transcript before classifying the test.
    if {!$load_failed} {

        if {[catch {run -all} run_error]} {
            puts "SIMULATION RUN MESSAGE: $run_error"
            set run_failed 1
        }

        catch {quit -sim}
    }

    # Stop transcript capture.
    transcript file ""

    # Read individual log.
    set log_text ""

    if {[file exists $log_file]} {
        set fp [open $log_file r]
        set log_text [read $fp]
        close $fp
    }

    # FAILURE DETECTION
    # -------------------------------------------------

    set failed $load_failed

    if {[regexp -nocase \
        {FAIL:|TEST[ _]FAILED|FATAL:|ERROR:|Error loading design|Optimization failed} \
        $log_text]} {

        set failed 1
    }

    # A run-command exception without a PASS banner is a failure.
    # Normal $finish/Break with a PASS banner is accepted.
    set passed 0

    if {[regexp -nocase {PASSED} $log_text]} {
        set passed 1
    }

    if {$run_failed && !$passed} {
        set failed 1
    }

    # RESULT CLASSIFICATION
    # -------------------------------------------------

    if {$failed} {

        incr failed_tests
        lappend failed_list $test_name

        puts "RESULT: FAIL - $test_name"

    } elseif {$passed} {

        incr passed_tests

        puts "RESULT: PASS - $test_name"

    } else {

        incr inconclusive_tests
        lappend inconclusive_list $test_name

        puts "RESULT: INCONCLUSIVE - $test_name"
    }
}

# RUN ALL TESTBENCHES
# -------------------------------------------------

foreach test_name $tests {
    run_test $test_name
}

# WRITE REGRESSION SUMMARY
# -------------------------------------------------

set fp [open regression.log w]

puts $fp " RV32I SINGLE-CYCLE REGRESSION SUMMARY"
puts $fp "-------------------------------------------------"

puts $fp "Total testbenches : $total_tests"
puts $fp "Passed            : $passed_tests"
puts $fp "Failed            : $failed_tests"
puts $fp "Inconclusive      : $inconclusive_tests"

if {$failed_tests > 0} {

    puts $fp "\nFAILED TESTBENCHES:"

    foreach name $failed_list {
        puts $fp "  $name"
    }
}

if {$inconclusive_tests > 0} {

    puts $fp "\nINCONCLUSIVE TESTBENCHES:"

    foreach name $inconclusive_list {
        puts $fp "  $name"
    }
}

if {$failed_tests == 0 && $inconclusive_tests == 0} {

    puts $fp "\nFINAL RESULT: REGRESSION PASSED"

} else {

    puts $fp "\nFINAL RESULT: REGRESSION NOT PASSED"
}


close $fp

# DISPLAY SUMMARY IN QUESTA TRANSCRIPT

puts "\n-------------------------------------------------"
puts "RV32I REGRESSION SUMMARY"

puts "Total: $total_tests | Passed: $passed_tests | Failed: $failed_tests | Inconclusive: $inconclusive_tests"

if {$failed_tests == 0 && $inconclusive_tests == 0} {

    puts "FINAL RESULT: REGRESSION PASSED"

} else {

    puts "FINAL RESULT: REGRESSION NOT PASSED"
}

puts "Main report: regression.log"
puts "Individual logs: regression_reports/"