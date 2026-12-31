
module tb_datapath;

    logic clk;

    logic [3:0] rs1, rs2, rd;
    logic [3:0] alu_op;
    logic reg_write;

    logic zero, negative, carry, overflow;
    logic [31:0] alu_result;

    integer passed = 0;
    integer failed = 0;

    // Instantiate the complete datapath
    datapath DUT (
        .clk(clk),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .alu_op(alu_op),
        .reg_write(reg_write),
        .zero(zero),
        .negative(negative),
        .carry(carry),
        .overflow(overflow),
        .alu_result(alu_result)
    );

    // Clock: 10 ns period
    initial clk = 0;
    always #5 clk = ~clk;


    // Task to perform and verify one datapath operation
    task automatic run_operation(
        input integer test_no,
        input logic [3:0] op,
        input logic [3:0] source1,
        input logic [3:0] source2,
        input logic [3:0] destination,
        input logic [31:0] expected_result,
        input logic expected_zero,
        input logic expected_negative,
        input logic expected_carry,
        input logic expected_overflow
    );

        logic test_failed;

        begin
            test_failed = 0;

            // Set up operation
            @(negedge clk);

            rs1 = source1;
            rs2 = source2;
            rd = destination;
            alu_op = op;
            reg_write = 1;

            // Check combinational ALU result and flags
            #1;

            if (alu_result !== expected_result ||
                zero !== expected_zero ||
                negative !== expected_negative ||
                carry !== expected_carry ||
                overflow !== expected_overflow) begin

                $display("TEST %0d FAILED: ALU output", test_no);

                $display("Expected result: %h", expected_result);
                $display("Actual result:   %h", alu_result);

                test_failed = 1;
            end

            // Wait for register write
            @(posedge clk);
            #1;

            // Check destination register
            if (DUT.RF.registers[destination] !== expected_result) begin

                $display("TEST %0d FAILED: Register write", test_no);

                $display("Expected: %h", expected_result);
                $display("Actual:   %h",
                         DUT.RF.registers[destination]);

                test_failed = 1;
            end

            if (test_failed) begin
                failed = failed + 1;
            end
            else begin
                $display("TEST %0d PASSED", test_no);
                passed = passed + 1;
            end

            // Disable writing before the next operation
            @(negedge clk);
            reg_write = 0;

        end
    endtask


    initial begin

        $dumpfile("datapath.vcd");
        $dumpvars(0, tb_datapath);

        // Initialise control signals
        rs1 = 0;
        rs2 = 0;
        rd = 0;
        alu_op = 0;
        reg_write = 0;

        // ------------------------------------------------
        // PRELOAD REGISTERS
        // ------------------------------------------------

        // Testbench hierarchical access is used here
        // because our current datapath has no external
        // input-data/write-back path.

        DUT.RF.registers[0]  = 32'd15;
        DUT.RF.registers[1]  = 32'd20;

        DUT.RF.registers[6]  = 32'hFFFFFFFF;
        DUT.RF.registers[7]  = 32'd1;

        DUT.RF.registers[8]  = 32'd3;
        DUT.RF.registers[9]  = 32'd4;

        DUT.RF.registers[10] = 32'h7FFFFFFF;
        DUT.RF.registers[11] = 32'd1;

        DUT.RF.registers[12] = 32'hFFFFFFFF;
        DUT.RF.registers[13] = 32'd1;

        DUT.RF.registers[14] = 32'hFFFFFFFF;
        DUT.RF.registers[15] = 32'd4;


        // ------------------------------------------------
        // INTEGRATED DATAPATH TESTS
        // ------------------------------------------------

        // TEST 1: R2 = R0 + R1
        // 15 + 20 = 35

        run_operation(
            1, 4'b0000, 0, 1, 2,
            32'd35, 0, 0, 0, 0
        );


        // TEST 2: R3 = R2 - R1
        // 35 - 20 = 15

        run_operation(
            2, 4'b0001, 2, 1, 3,
            32'd15, 0, 0, 1, 0
        );


        // TEST 3: R4 = R0 AND R1
        // 15 AND 20 = 4

        run_operation(
            3, 4'b0010, 0, 1, 4,
            32'd4, 0, 0, 0, 0
        );


        // TEST 4: R5 = R0 XOR R1
        // 15 XOR 20 = 27

        run_operation(
            4, 4'b0100, 0, 1, 5,
            32'd27, 0, 0, 0, 0
        );


        // TEST 5: Signed comparison
        // -1 < 1 = true

        run_operation(
            5, 4'b1011, 6, 7, 2,
            32'd1, 0, 0, 0, 0
        );


        // TEST 6: Shift left
        // 3 << 4 = 48

        run_operation(
            6, 4'b1000, 8, 9, 3,
            32'd48, 0, 0, 0, 0
        );


        // TEST 7: Subtract register from itself
        // 15 - 15 = 0

        run_operation(
            7, 4'b0001, 0, 0, 4,
            32'd0, 1, 0, 1, 0
        );


        // TEST 8: Signed addition overflow
        // 7FFFFFFF + 1 = 80000000

        run_operation(
            8, 4'b0000, 10, 11, 5,
            32'h80000000, 0, 1, 0, 1
        );


        // TEST 9: Unsigned addition carry
        // FFFFFFFF + 1 = 0

        run_operation(
            9, 4'b0000, 12, 13, 6,
            32'h00000000, 1, 0, 1, 0
        );


        // TEST 10: Unsigned comparison
        // FFFFFFFF < 1 = false

        run_operation(
            10, 4'b1100, 12, 13, 7,
            32'd0, 1, 0, 0, 0
        );


        // TEST 11: Logical right shift
        // FFFFFFFF >> 4 = 0FFFFFFF

        run_operation(
            11, 4'b1001, 14, 15, 8,
            32'h0FFFFFFF, 0, 0, 0, 0
        );


        // TEST 12: Arithmetic right shift
        // FFFFFFFF >>> 4 = FFFFFFFF

        run_operation(
            12, 4'b1010, 14, 15, 9,
            32'hFFFFFFFF, 0, 1, 0, 0
        );


        // ------------------------------------------------
        // FINAL SUMMARY
        // ------------------------------------------------

        $display("\n================================");
        $display("INTEGRATED DATAPATH TEST SUMMARY");
        $display("================================");

        $display("Total tests : %0d", passed + failed);
        $display("Passed      : %0d", passed);
        $display("Failed      : %0d", failed);

        $display("================================");

        $finish;

    end

endmodule
