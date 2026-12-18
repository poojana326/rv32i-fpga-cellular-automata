`timescale 1ns / 1ps

module tb_decoder_extend;

    logic [31:0] instr;
    logic [1:0]  PCS;
    logic [1:0]  result_src;
    logic        mem_write;
    logic [3:0]  alu_control;
    logic [1:0]  alu_src_a;
    logic [1:0]  alu_src_b;
    logic [2:0]  imm_src;
    logic        reg_write;
    logic [31:0] ext_imm;

    int pass_count = 0;
    int fail_count = 0;

    Decoder u_dut_decoder (
        .instr      (instr),
        .PCS        (PCS),
        .result_src (result_src),
        .mem_write  (mem_write),
        .alu_control(alu_control),
        .alu_src_a  (alu_src_a),
        .alu_src_b  (alu_src_b),
        .imm_src    (imm_src),
        .reg_write  (reg_write)
    );

    Extend u_dut_extend (
        .instr_imm(instr[31:7]),
        .imm_src  (imm_src),
        .ext_imm  (ext_imm)
    );

    task automatic check_decode(
        input string       name,
        input logic [31:0] test_instr,
        input logic [31:0] exp_imm,
        input logic        exp_reg_write,
        input logic        exp_mem_write,
        input logic [1:0]  exp_pcs,
        input logic [3:0]  exp_alu_ctrl
    );
        instr = test_instr;
        #5;
        if (ext_imm === exp_imm &&
            reg_write === exp_reg_write &&
            mem_write === exp_mem_write &&
            PCS === exp_pcs &&
            alu_control === exp_alu_ctrl) begin
            pass_count++;
            $display("[PASS] %-22s | imm=0x%08h PCS=%b regW=%b memW=%b aluCtrl=%b",
                     name, ext_imm, PCS, reg_write, mem_write, alu_control);
        end else begin
            fail_count++;
            $error("[FAIL] %-22s | got imm=0x%08h (exp 0x%08h), PCS=%b (exp %b), aluCtrl=%b (exp %b)",
                   name, ext_imm, exp_imm, PCS, exp_pcs, alu_control, exp_alu_ctrl);
        end
        #5;
    endtask

    initial begin
        $display("=== Starting Self-Checking RV32I Decoder & Immediate Extender Testbench ===");

        check_decode("addi x20, x20, -8", 32'hFF8A_0A13, 32'hFFFF_FFF8, 1'b1, 1'b0, 2'b00, 4'b0000);
        check_decode("lw   x5, 12(x2)",   32'h00C1_2283, 32'h0000_000C, 1'b1, 1'b0, 2'b00, 4'b0000);
        check_decode("sw   x5, 8(x2)",    32'h0051_2423, 32'h0000_0008, 1'b0, 1'b1, 2'b00, 4'b0000);
        check_decode("beq  x1, x2, 16",   32'h0020_8863, 32'h0000_0010, 1'b0, 1'b0, 2'b01, 4'b0001);
        check_decode("jal  x0, 32",       32'h0200_006F, 32'h0000_0020, 1'b1, 1'b0, 2'b10, 4'b0000);
        check_decode("add  x3, x1, x2",   32'h0020_81B3, 32'h0020_8000, 1'b1, 1'b0, 2'b00, 4'b0000);
        check_decode("sub  x3, x1, x2",   32'h4020_81B3, 32'h4020_8000, 1'b1, 1'b0, 2'b00, 4'b0001);
        check_decode("lui  x5, 0x12345",  32'h1234_52B7, 32'h1234_5000, 1'b1, 1'b0, 2'b00, 4'b0000);
        check_decode("auipc x5, 0x1",     32'h0000_1297, 32'h0000_1000, 1'b1, 1'b0, 2'b00, 4'b0000);
        check_decode("jalr x1, 4(x2)",    32'h0041_00E7, 32'h0000_0004, 1'b1, 1'b0, 2'b11, 4'b0000);

        $display("=== Summary: %0d PASSED, %0d FAILED ===", pass_count, fail_count);
        if (fail_count != 0) $fatal(1, "Decoder/Extend unit tests failed.");
        $finish;
    end

endmodule
