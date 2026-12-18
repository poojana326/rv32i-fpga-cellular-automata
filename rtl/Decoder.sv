`timescale 1ns / 1ps

module Decoder (
    input  logic [31:0] instr,
    output logic [1:0]  PCS,
    output logic [1:0]  result_src,   // 00=ALU, 01=MEM, 10=PC+4
    output logic        mem_write,
    output logic [3:0]  alu_control,
    output logic [1:0]  alu_src_a,
    output logic [1:0]  alu_src_b,
    output logic [2:0]  imm_src,
    output logic        reg_write
);

    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    assign opcode = instr[6:0];
    assign funct3 = instr[14:12];
    assign funct7 = instr[31:25];

    always_comb begin
        PCS         = 2'b00;
        result_src  = 2'b00;
        reg_write   = 1'b0;
        mem_write   = 1'b0;
        alu_src_a   = 2'b00;
        alu_src_b   = 2'b00;
        imm_src     = 3'b000;
        alu_control = 4'b0000;

        case (opcode)
            // R-type ALU operations
            7'h33: begin
                PCS         = 2'b00;
                result_src  = 2'b00;
                reg_write   = 1'b1;
                mem_write   = 1'b0;
                alu_src_a   = 2'b00; // RD1
                alu_src_b   = 2'b00; // RD2
                imm_src     = 3'b000;
                alu_control = {funct3, funct7[5]};
            end

            // I-type immediate ALU operations
            7'h13: begin
                PCS         = 2'b00;
                result_src  = 2'b00;
                reg_write   = 1'b1;
                mem_write   = 1'b0;
                alu_src_a   = 2'b00; // RD1
                alu_src_b   = 2'b11; // ext_imm
                imm_src     = 3'b011; // I-type
                alu_control = {funct3, ((funct3 == 3'b101) ? instr[30] : 1'b0)};
            end

            // Load (LW)
            7'h03: begin
                PCS         = 2'b00;
                result_src  = 2'b01; // memory read data
                reg_write   = 1'b1;
                mem_write   = 1'b0;
                alu_src_a   = 2'b00; // RD1
                alu_src_b   = 2'b11; // ext_imm
                imm_src     = 3'b011; // I-type
                alu_control = 4'b0000; // ADD
            end

            // Store (SW)
            7'h23: begin
                PCS         = 2'b00;
                result_src  = 2'b00;
                reg_write   = 1'b0;
                mem_write   = 1'b1;
                alu_src_a   = 2'b00; // RD1
                alu_src_b   = 2'b11; // ext_imm
                imm_src     = 3'b110; // S-type
                alu_control = 4'b0000; // ADD
            end

            // Conditional branches (BEQ, BNE, BLT, BGE, BLTU, BGEU)
            7'h63: begin
                PCS         = 2'b01;
                result_src  = 2'b00;
                reg_write   = 1'b0;
                mem_write   = 1'b0;
                alu_src_a   = 2'b00; // RD1
                alu_src_b   = 2'b00; // RD2
                imm_src     = 3'b111; // B-type
                alu_control = 4'b0001; // SUB
            end

            // Jump and Link (JAL)
            7'h6F: begin
                PCS         = 2'b10;
                result_src  = 2'b10; // PC+4
                reg_write   = 1'b1;
                mem_write   = 1'b0;
                alu_src_a   = 2'b00;
                alu_src_b   = 2'b00;
                imm_src     = 3'b010; // J-type
                alu_control = 4'b0000;
            end

            // Add Upper Immediate to PC (AUIPC)
            7'h17: begin
                PCS         = 2'b00;
                result_src  = 2'b00; // ALU result
                reg_write   = 1'b1;
                mem_write   = 1'b0;
                alu_src_a   = 2'b11; // PC
                alu_src_b   = 2'b11; // ext_imm
                imm_src     = 3'b000; // U-type
                alu_control = 4'b0000; // ADD
            end

            // Load Upper Immediate (LUI)
            7'h37: begin
                PCS         = 2'b00;
                result_src  = 2'b00; // ALU result
                reg_write   = 1'b1;
                mem_write   = 1'b0;
                alu_src_a   = 2'b01; // 0
                alu_src_b   = 2'b11; // ext_imm
                imm_src     = 3'b000; // U-type
                alu_control = 4'b0000; // ADD
            end

            // Jump and Link Register (JALR)
            7'h67: begin
                PCS         = 2'b11;
                result_src  = 2'b10; // PC+4
                reg_write   = 1'b1;
                mem_write   = 1'b0;
                alu_src_a   = 2'b00; // RD1
                alu_src_b   = 2'b11; // ext_imm
                imm_src     = 3'b011; // I-type
                alu_control = 4'b0000; // ADD
            end

            default: begin
                PCS         = 2'b00;
                result_src  = 2'b00;
                reg_write   = 1'b0;
                mem_write   = 1'b0;
                alu_src_a   = 2'b00;
                alu_src_b   = 2'b00;
                imm_src     = 3'b000;
                alu_control = 4'b0000;
            end
        endcase
    end

endmodule
