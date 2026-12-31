module alu32 (
    input  logic [31:0] A,
    input  logic [31:0] B,
    input  logic [3:0]  alu_op,

    output logic [31:0] Y,

    output logic zero,
    output logic negative,
    output logic carry,
    output logic overflow
);

    logic [32:0] arithmetic_result;

    always_comb begin

        // Default values
        Y = 32'b0;
        arithmetic_result = 33'b0;
        carry = 1'b0;
        overflow = 1'b0;

        case (alu_op)

            4'b0000: begin  // ADD
                arithmetic_result =
                    {1'b0, A} + {1'b0, B};

                Y = arithmetic_result[31:0];
                carry = arithmetic_result[32];

                overflow =
                    (~(A[31] ^ B[31])) & (Y[31] ^ A[31]);
            end

            4'b0001: begin  // SUB
                arithmetic_result =
                    {1'b0, A} + {1'b0, ~B} + 33'd1;

                Y = arithmetic_result[31:0];
                carry = arithmetic_result[32];

                overflow =
                    (A[31] ^ B[31]) & (Y[31] ^ A[31]);
            end

            4'b0010: Y = A & B;       // AND
            4'b0011: Y = A | B;       // OR
            4'b0100: Y = A ^ B;       // XOR
            4'b0101: Y = ~(A & B);    // NAND
            4'b0110: Y = ~(A | B);    // NOR
            4'b0111: Y = ~A;          // NOT

            4'b1000: Y = A << B[4:0]; // SLL
            4'b1001: Y = A >> B[4:0]; // SRL
            4'b1010: Y = $signed(A) >>> B[4:0]; // SRA

            4'b1011: begin            // SLT
                Y = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;
            end

            4'b1100: begin            // SLTU
                Y = (A < B) ? 32'd1 : 32'd0;
            end

            default: Y = 32'b0;

        endcase

        // Status flags
        zero = (Y == 32'b0);
        negative = Y[31];

    end

endmodule


module register_file (
    input  logic        clk,

    // Read addresses
    input  logic [3:0]  read_addr1,
    input  logic [3:0]  read_addr2,

    // Write address and data
    input  logic [3:0]  write_addr,
    input  logic [31:0] write_data,
    input  logic        write_enable,

    // Read outputs
    output logic [31:0] read_data1,
    output logic [31:0] read_data2
);

    // 16 registers, each 32 bits wide
    logic [31:0] registers [0:15];

    // Synchronous write
    always_ff @(posedge clk) begin
        if (write_enable) begin
            registers[write_addr] <= write_data;
        end
    end

    // Asynchronous reads
    always_comb begin
        read_data1 = registers[read_addr1];
        read_data2 = registers[read_addr2];
    end

endmodule

module datapath (
    input  logic        clk,

    // Register addresses
    input  logic [3:0]  rs1,
    input  logic [3:0]  rs2,
    input  logic [3:0]  rd,

    // Control signals
    input  logic [3:0]  alu_op,
    input  logic        reg_write,

    // Status flags
    output logic        zero,
    output logic        negative,
    output logic        carry,
    output logic        overflow,

    // Result visibility
    output logic [31:0] alu_result
);

    // Internal operand wires
    logic [31:0] operand_A;
    logic [31:0] operand_B;

    // Register file
    register_file RF (
        .clk(clk),

        .read_addr1(rs1),
        .read_addr2(rs2),

        .write_addr(rd),
        .write_data(alu_result),
        .write_enable(reg_write),

        .read_data1(operand_A),
        .read_data2(operand_B)
    );

    // ALU
    alu32 ALU (
        .A(operand_A),
        .B(operand_B),
        .alu_op(alu_op),

        .Y(alu_result),

        .zero(zero),
        .negative(negative),
        .carry(carry),
        .overflow(overflow)
    );

endmodule

