`timescale 1ns / 1ps

module Extend (
    input  logic [31:7] instr_imm,
    input  logic [2:0]  imm_src,
    output logic [31:0] ext_imm
);

    always_comb begin
        case (imm_src)
            3'b000: begin // U-type
                ext_imm = {instr_imm[31:12], 12'b0};
            end
            3'b011: begin // I-type
                ext_imm = {{20{instr_imm[31]}}, instr_imm[31:20]};
            end
            3'b110: begin // S-type
                ext_imm = {{20{instr_imm[31]}}, instr_imm[31:25], instr_imm[11:7]};
            end
            3'b111: begin // B-type
                ext_imm = {{19{instr_imm[31]}}, instr_imm[31], instr_imm[7],
                           instr_imm[30:25], instr_imm[11:8], 1'b0};
            end
            3'b010: begin // J-type
                ext_imm = {{11{instr_imm[31]}}, instr_imm[31], instr_imm[19:12],
                           instr_imm[20], instr_imm[30:21], 1'b0};
            end
            default: begin
                ext_imm = 32'b0;
            end
        endcase
    end

endmodule
