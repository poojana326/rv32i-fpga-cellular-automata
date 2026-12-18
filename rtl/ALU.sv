`timescale 1ns / 1ps

module ALU (
    input  logic [31:0] src_a,
    input  logic [31:0] src_b,
    input  logic [3:0]  control,
    output logic [31:0] result,
    output logic [2:0]  flags    // {eq, lt, ltu}
);

    always_comb begin
        case (control)
            4'b0000: result = src_a + src_b;                                      // ADD
            4'b0001: result = src_a - src_b;                                      // SUB
            4'b0010: result = src_a << src_b[4:0];                                // SLL
            4'b0011: result = ($signed(src_a) < $signed(src_b)) ? 32'd1 : 32'd0;  // SLT
            4'b0100: result = (src_a < src_b) ? 32'd1 : 32'd0;                    // SLTU
            4'b1000: result = src_a ^ src_b;                                      // XOR
            4'b1010: result = src_a >> src_b[4:0];                                // SRL
            4'b1011: result = $signed(src_a) >>> src_b[4:0];                      // SRA
            4'b1100: result = src_a | src_b;                                      // OR
            4'b1110: result = src_a & src_b;                                      // AND
            default: result = 32'b0;
        endcase

        flags[2] = (src_a == src_b);                   // eq
        flags[1] = ($signed(src_a) < $signed(src_b));  // lt (signed)
        flags[0] = (src_a < src_b);                    // ltu (unsigned)
    end

endmodule
