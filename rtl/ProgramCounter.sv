`timescale 1ns / 1ps

module ProgramCounter #(
    parameter logic [31:0] RESET_ADDR = 32'h0000_0000
) (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] pc_in,
    output logic [31:0] pc
);

    initial begin
        pc = RESET_ADDR;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            pc <= RESET_ADDR;
        end else begin
            pc <= pc_in;
        end
    end

endmodule
