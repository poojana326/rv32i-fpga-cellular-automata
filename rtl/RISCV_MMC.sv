`timescale 1ns / 1ps

module RISCV_MMC (
    input  logic        clk,
    input  logic        rst,
    input  logic [31:0] instr,
    input  logic [31:0] mem_read_data,
    output logic        mem_read,
    output logic        mem_write,
    output logic [31:0] PC,
    output logic [31:0] alu_result,
    output logic [31:0] mem_write_data
);

    // Control signals
    logic [1:0] PCS;
    logic [1:0] result_src;   // 00=ALU, 01=MEM, 10=PC+4
    logic       mem_write_int;
    logic [3:0] alu_control;
    logic [1:0] alu_src_a;
    logic [1:0] alu_src_b;
    logic [2:0] imm_src;
    logic       reg_write;

    assign mem_read  = (result_src == 2'b01);
    assign mem_write = mem_write_int;

    // Register specifiers
    logic [4:0] rs1, rs2, rd;
    assign rs1 = instr[19:15];
    assign rs2 = instr[24:20];
    assign rd  = instr[11:7];

    // Datapath signals
    logic [31:0] ext_imm;
    logic [31:0] RD1, RD2, WD;
    logic [31:0] src_a, src_b;
    logic [2:0]  flags;

    // ALU operand A mux: 00 -> RD1, 01 -> 0, 11 -> PC
    assign src_a = (alu_src_a == 2'b00) ? RD1   :
                   (alu_src_a == 2'b01) ? 32'b0 :
                   (alu_src_a == 2'b11) ? PC    :
                                          32'b0;

    // ALU operand B mux: 00 -> RD2, 11 -> ext_imm
    assign src_b = (alu_src_b == 2'b00) ? RD2     :
                   (alu_src_b == 2'b11) ? ext_imm :
                                          32'b0;

    assign mem_write_data = RD2;

    // Next-PC datapath
    logic        PC_src;
    logic [31:0] PC_plus4;
    logic [31:0] PC_branch_jump_target;
    logic [31:0] PC_jalr_target;
    logic [31:0] PC_next;

    assign PC_plus4              = PC + 32'd4;
    assign PC_branch_jump_target = PC + ext_imm;
    assign PC_jalr_target        = {alu_result[31:1], 1'b0}; // (rs1 + imm) & ~1

    assign PC_next = (PCS == 2'b11) ? PC_jalr_target        :
                     (PC_src)       ? PC_branch_jump_target :
                                      PC_plus4;

    // Writeback mux: 00 -> ALU, 01 -> MEM, 10 -> PC+4
    assign WD = (result_src == 2'b00) ? alu_result    :
                (result_src == 2'b01) ? mem_read_data :
                (result_src == 2'b10) ? PC_plus4      :
                                        32'b0;

    Extend u_extend (
        .instr_imm(instr[31:7]),
        .imm_src  (imm_src),
        .ext_imm  (ext_imm)
    );

    Decoder u_decoder (
        .instr      (instr),
        .PCS        (PCS),
        .result_src (result_src),
        .mem_write  (mem_write_int),
        .alu_control(alu_control),
        .alu_src_a  (alu_src_a),
        .alu_src_b  (alu_src_b),
        .imm_src    (imm_src),
        .reg_write  (reg_write)
    );

    ALU u_alu (
        .src_a  (src_a),
        .src_b  (src_b),
        .control(alu_control),
        .result (alu_result),
        .flags  (flags)
    );

    RegFile u_regfile (
        .clk(clk),
        .we (reg_write),
        .rs1(rs1),
        .rs2(rs2),
        .rd (rd),
        .WD (WD),
        .RD1(RD1),
        .RD2(RD2)
    );

    PC_Logic u_pc_logic (
        .PCS      (PCS),
        .funct3   (instr[14:12]),
        .alu_flags(flags),
        .PC_src   (PC_src)
    );

    ProgramCounter u_pc (
        .clk  (clk),
        .rst  (rst),
        .pc_in(PC_next),
        .pc   (PC)
    );

endmodule
