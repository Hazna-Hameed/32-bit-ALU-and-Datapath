
module tb;

    logic [31:0] A, B;
    logic [3:0] alu_op;

    logic [31:0] Y;
    logic zero, negative, carry, overflow;

    integer passed;
    integer failed;

    // Instantiate the ALU
    alu32 DUT (
        .A(A),
        .B(B),
        .alu_op(alu_op),
        .Y(Y),
        .zero(zero),
        .negative(negative),
        .carry(carry),
        .overflow(overflow)
    );

    // Reusable verification task
    task automatic check_result(
        input string test_name,
        input logic [31:0] expected_Y,
        input logic expected_zero,
        input logic expected_negative,
        input logic expected_carry,
        input logic expected_overflow
    );

      
        begin
            #10;

            if (
                Y !== expected_Y ||
                zero !== expected_zero ||
                negative !== expected_negative ||
                carry !== expected_carry ||
                overflow !== expected_overflow
            ) begin

                $display("FAIL: %s", test_name);

                $display("Expected: Y=%h Z=%b N=%b C=%b V=%b",
                    expected_Y, expected_zero, expected_negative,
                    expected_carry, expected_overflow);

                $display("Actual:   Y=%h Z=%b N=%b C=%b V=%b",
                    Y, zero, negative, carry, overflow);

                failed = failed + 1;

            end
            else begin
                $display("PASS: %s", test_name);
                passed = passed + 1;
            end

        end

    endtask

  
    // ==========================================
    // RANDOMISED VERIFICATION TASK
    // ==========================================

    task automatic random_check;

        logic [32:0] ref_arith;
        logic [31:0] expected_Y;

        logic expected_zero;
        logic expected_negative;
        logic expected_carry;
        logic expected_overflow;

        integer op;

        begin

            // Generate random operands and operation
            A = $urandom;
            B = $urandom;
            op = $urandom_range(0, 12);
            alu_op = op;

            // Initialise expected values
            expected_Y = 32'b0;
            ref_arith = 33'b0;
            expected_carry = 0;
            expected_overflow = 0;

            // Independent reference calculation
            case (op)

                0: begin // ADD
                    ref_arith = {1'b0, A} + {1'b0, B};
                    expected_Y = ref_arith[31:0];
                    expected_carry = ref_arith[32];

                    expected_overflow =
                        (~(A[31] ^ B[31])) &
                        (expected_Y[31] ^ A[31]);
                end

                1: begin // SUB
                    ref_arith =
                        {1'b0, A} + {1'b0, ~B} + 33'd1;

                    expected_Y = ref_arith[31:0];
                    expected_carry = ref_arith[32];

                    expected_overflow =
                        (A[31] ^ B[31]) &
                        (expected_Y[31] ^ A[31]);
                end

                2: expected_Y = A & B;
                3: expected_Y = A | B;
                4: expected_Y = A ^ B;
                5: expected_Y = ~(A & B);
                6: expected_Y = ~(A | B);
                7: expected_Y = ~A;

                8: expected_Y = A << B[4:0];
                9: expected_Y = A >> B[4:0];
                10: expected_Y = $signed(A) >>> B[4:0];

                11: expected_Y =
                    ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;

                12: expected_Y =
                    (A < B) ? 32'd1 : 32'd0;

            endcase

            // Calculate expected result flags
            expected_zero = (expected_Y == 32'b0);
            expected_negative = expected_Y[31];

            // Allow combinational logic to settle
            #10;

            // Compare actual and expected results
            if (
                Y !== expected_Y ||
                zero !== expected_zero ||
                negative !== expected_negative ||
                carry !== expected_carry ||
                overflow !== expected_overflow
            ) begin

                $display("RANDOM TEST FAILED");
                $display("A=%h B=%h OP=%0d", A, B, op);

                $display("Expected Y=%h Z=%b N=%b C=%b V=%b",
                    expected_Y, expected_zero, expected_negative,
                    expected_carry, expected_overflow);

                $display("Actual   Y=%h Z=%b N=%b C=%b V=%b",
                    Y, zero, negative, carry, overflow);

                failed = failed + 1;

            end
            else begin
                passed = passed + 1;
            end

        end

    endtask

  

    initial begin

        $dumpfile("dump.vcd");
        $dumpvars(0, tb);

        passed = 0;
        failed = 0;

        // TEST 1: ADD
        A = 32'd10;
        B = 32'd20;
        alu_op = 4'b0000;
        check_result("ADD", 32'd30, 0, 0, 0, 0);

        // TEST 2: SUB
        A = 32'd50;
        B = 32'd20;
        alu_op = 4'b0001;
        check_result("SUB", 32'd30, 0, 0, 1, 0);

        // TEST 3: AND
        A = 32'hF;
        B = 32'hA;
        alu_op = 4'b0010;
        check_result("AND", 32'hA, 0, 0, 0, 0);

        // TEST 4: OR
        A = 32'hF;
        B = 32'hA;
        alu_op = 4'b0011;
        check_result("OR", 32'hF, 0, 0, 0, 0);

        // TEST 5: XOR
        A = 32'hF;
        B = 32'hA;
        alu_op = 4'b0100;
        check_result("XOR", 32'h5, 0, 0, 0, 0);

        // TEST 6: NAND
        A = 32'hF;
        B = 32'hA;
        alu_op = 4'b0101;
        check_result("NAND", 32'hFFFFFFF5, 0, 1, 0, 0);

        // TEST 7: NOR
        A = 32'hF;
        B = 32'hA;
        alu_op = 4'b0110;
        check_result("NOR", 32'hFFFFFFF0, 0, 1, 0, 0);

        // TEST 8: NOT
        A = 32'h0000000F;
        B = 32'd0;
        alu_op = 4'b0111;
        check_result("NOT", 32'hFFFFFFF0, 0, 1, 0, 0);

        // TEST 9: SHIFT LEFT
        A = 32'd1;
        B = 32'd4;
        alu_op = 4'b1000;
        check_result("SLL", 32'd16, 0, 0, 0, 0);

        // TEST 10: LOGICAL SHIFT RIGHT
        A = 32'd16;
        B = 32'd2;
        alu_op = 4'b1001;
        check_result("SRL", 32'd4, 0, 0, 0, 0);

        // TEST 11: ARITHMETIC SHIFT RIGHT
        A = 32'hFFFFFFF0;
        B = 32'd2;
        alu_op = 4'b1010;
        check_result("SRA", 32'hFFFFFFFC, 0, 1, 0, 0);

        // TEST 12: SIGNED LESS THAN
        A = -32'sd5;
        B = 32'd3;
        alu_op = 4'b1011;
        check_result("SLT", 32'd1, 0, 0, 0, 0);

        // TEST 13: UNSIGNED LESS THAN
        A = 32'd3;
        B = 32'd5;
        alu_op = 4'b1100;
        check_result("SLTU", 32'd1, 0, 0, 0, 0);

        // TEST 14: SIGNED OVERFLOW
        A = 32'h7FFFFFFF;
        B = 32'd1;
        alu_op = 4'b0000;
        check_result("ADD OVERFLOW",
                     32'h80000000, 0, 1, 0, 1);

        // TEST 15: UNSIGNED CARRY
        A = 32'hFFFFFFFF;
        B = 32'd1;
        alu_op = 4'b0000;
        check_result("ADD CARRY",
                     32'h00000000, 1, 0, 1, 0);

        // TEST 16: NEGATIVE SUBTRACTION
        A = 32'd5;
        B = 32'd10;
        alu_op = 4'b0001;
        check_result("NEGATIVE SUB",
                     32'hFFFFFFFB, 0, 1, 0, 0);

        // TEST 17: ZERO RESULT
        A = 32'd10;
        B = 32'd10;
        alu_op = 4'b0001;
        check_result("ZERO RESULT",
                     32'd0, 1, 0, 1, 0);
      
      
        // ==========================================
        // BOUNDARY VALUE TESTING
        // ==========================================

        // TEST 18: Zero + Zero
        A = 32'd0;
        B = 32'd0;
        alu_op = 4'b0000;
        check_result("ADD ZERO", 32'd0, 1, 0, 0, 0);

        // TEST 19: Most negative signed number + (-1)
        A = 32'h80000000;
        B = 32'hFFFFFFFF;
        alu_op = 4'b0000;
        check_result("ADD SIGNED MIN - 1",
                     32'h7FFFFFFF, 0, 0, 1, 1);

        // TEST 20: Zero - One
        A = 32'd0;
        B = 32'd1;
        alu_op = 4'b0001;
        check_result("SUB ZERO - ONE",
                     32'hFFFFFFFF, 0, 1, 0, 0);

        // TEST 21: Signed minimum - 1
        A = 32'h80000000;
        B = 32'd1;
        alu_op = 4'b0001;
        check_result("SUB SIGNED MIN",
                     32'h7FFFFFFF, 0, 0, 1, 1);

        // TEST 22: Shift left by maximum amount
        A = 32'd1;
        B = 32'd31;
        alu_op = 4'b1000;
        check_result("SLL BY 31",
                     32'h80000000, 0, 1, 0, 0);

        // TEST 23: Logical right shift by maximum amount
        A = 32'hFFFFFFFF;
        B = 32'd31;
        alu_op = 4'b1001;
        check_result("SRL BY 31",
                     32'd1, 0, 0, 0, 0);

        // TEST 24: Arithmetic right shift by maximum amount
        A = 32'hFFFFFFFF;
        B = 32'd31;
        alu_op = 4'b1010;
        check_result("SRA BY 31",
                     32'hFFFFFFFF, 0, 1, 0, 0);

        // TEST 25: Shift amount 32
        // Only B[4:0] is used, so 32 becomes zero.
        A = 32'h12345678;
        B = 32'd32;
        alu_op = 4'b1000;
        check_result("SLL BY 32",
                     32'h12345678, 0, 0, 0, 0);

        // TEST 26: Signed comparison at extreme values
        A = 32'h80000000;
        B = 32'h7FFFFFFF;
        alu_op = 4'b1011;
        check_result("SLT MIN VS MAX",
                     32'd1, 0, 0, 0, 0);

        // TEST 27: Unsigned comparison at extreme values
        A = 32'h80000000;
        B = 32'h7FFFFFFF;
        alu_op = 4'b1100;
        check_result("SLTU HIGH VS LOW",
                     32'd0, 1, 0, 0, 0);
      
              // ==========================================
        // RANDOMISED TESTING
        // ==========================================

        $display("Starting 1000 random tests...");

        repeat (1000) begin
            random_check();
        end

        $display("Randomised testing completed.");


        // Final report
        $display("--------------------------------");
        $display("VERIFICATION SUMMARY");
        $display("Total tests: %0d", passed + failed);
        $display("Passed:      %0d", passed);
        $display("Failed:      %0d", failed);
        $display("--------------------------------");

        if (failed == 0)
            $display("ALL TESTS PASSED!");
        else
            $fatal(1, "VERIFICATION FAILED!");

        $finish;

    end

endmodule
