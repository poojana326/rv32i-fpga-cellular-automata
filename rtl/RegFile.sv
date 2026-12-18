`timescale 1ns / 1ps

module RegFile (
    input  logic        clk,
    input  logic        we,
    input  logic [4:0]  rs1,
    input  logic [4:0]  rs2,
    input  logic [4:0]  rd,
    input  logic [31:0] WD,
    output logic [31:0] RD1,
    output logic [31:0] RD2
);

    logic [31:0] reg_bank [0:31];

    always_comb begin
        RD1 = (rs1 == 5'd0) ? 32'b0 : reg_bank[rs1];
        RD2 = (rs2 == 5'd0) ? 32'b0 : reg_bank[rs2];
    end

    always_ff @(posedge clk) begin
        if (we && (rd != 5'd0)) begin
            reg_bank[rd] <= WD;
        end
    end

endmodule
