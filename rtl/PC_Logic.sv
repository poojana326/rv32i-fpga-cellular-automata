`timescale 1ns / 1ps

module PC_Logic (
    input  logic [1:0] PCS,
    input  logic [2:0] funct3,
    input  logic [2:0] alu_flags,   // {eq, lt, ltu}
    output logic       PC_src
);

    always_comb begin
        case (PCS)
            2'b00: PC_src = 1'b0;
            2'b01: begin
                case (funct3)
                    3'b000:  PC_src =  alu_flags[2]; // BEQ
                    3'b001:  PC_src = ~alu_flags[2]; // BNE
                    3'b100:  PC_src =  alu_flags[1]; // BLT
                    3'b101:  PC_src = ~alu_flags[1]; // BGE
                    3'b110:  PC_src =  alu_flags[0]; // BLTU
                    3'b111:  PC_src = ~alu_flags[0]; // BGEU
                    default: PC_src = 1'b0;
                endcase
            end
            2'b10:   PC_src = 1'b1; // JAL
            2'b11:   PC_src = 1'b1; // JALR (target selected in RISCV_MMC)
            default: PC_src = 1'b0;
        endcase
    end

endmodule
