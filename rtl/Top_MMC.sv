`timescale 1ns / 1ps

module TOP_MMC #(
    parameter bit    SIMULATION = 1'b0,
    parameter string IROM_FILE  = "AA_IROM.mem",
    parameter string DMEM_FILE  = "AA_DMEM.mem"
) (
    input  logic        clk,
    input  logic        btnCpuReset,   // Active-low CPU reset button on Nexys 4
    input  logic        btnC,
    input  logic        btnU,
    input  logic        btnL,
    input  logic        btnR,
    input  logic        btnD,
    input  logic [15:0] sw,
    output logic [15:0] led,
    output logic [6:0]  seg,
    output logic [7:0]  an
);

    localparam logic [31:0] LED_ADDRESS = 32'h0000_2400;
    localparam logic [31:0] SW_ADDRESS  = 32'h0000_2404;
    localparam logic [31:0] BTN_ADDRESS = 32'h0000_2408;
    localparam logic [31:0] SS_ADDRESS  = 32'h0000_2418;

    logic [31:0] instruction_rom [0:255];
    logic [31:0] data_memory     [0:255];

    logic        clk_cpu;
    logic [31:0] instr;
    logic [31:0] mem_read_data;
    logic        mem_read;
    logic        mem_we;
    logic [31:0] PC;
    logic [31:0] mem_addr;
    logic [31:0] mem_write_data;
    logic [31:0] seven_seg_data;

    // Parameterized clock generation: 1:1 in simulation, /16 divider on 100 MHz FPGA board
    generate
        if (SIMULATION) begin : gen_sim_clk
            assign clk_cpu = clk;
        end else begin : gen_hw_clk
            logic [3:0] clk_div = 4'd0;
            always_ff @(posedge clk) begin
                clk_div <= clk_div + 4'd1;
            end
            assign clk_cpu = clk_div[3]; // 100 MHz / 16 = 6.25 MHz
        end
    endgenerate

    initial begin
        $readmemh(IROM_FILE, instruction_rom);
        $readmemh(DMEM_FILE, data_memory);
        led            = 16'h0000;
        seven_seg_data = 32'h0000_0000;
    end

    // Instruction ROM read (0x0000_0000 - 0x0000_03FC, 256 x 32-bit words)
    always_comb begin
        if (PC < 32'h0000_0400) begin
            instr = instruction_rom[PC[9:2]];
        end else begin
            instr = 32'hBAAA_AAAD;
        end
    end

    // Data RAM & Memory-Mapped I/O read mux
    always_comb begin
        if (mem_addr >= 32'h0000_2000 && mem_addr <= 32'h0000_23FC) begin
            mem_read_data = data_memory[mem_addr[9:2]];
        end else if (mem_addr == SW_ADDRESS) begin
            mem_read_data = {16'b0, sw};
        end else if (mem_addr == BTN_ADDRESS) begin
            mem_read_data = {27'b0, btnC, btnU, btnL, btnR, btnD};
        end else begin
            mem_read_data = 32'hDDEE_AADD;
        end
    end

    // Synchronous Data RAM & Memory-Mapped I/O writes
    always_ff @(posedge clk_cpu) begin
        if (mem_we) begin
            if (mem_addr >= 32'h0000_2000 && mem_addr <= 32'h0000_23FC) begin
                data_memory[mem_addr[9:2]] <= mem_write_data;
            end else if (mem_addr == LED_ADDRESS) begin
                led <= mem_write_data[15:0];
            end else if (mem_addr == SS_ADDRESS) begin
                seven_seg_data <= mem_write_data;
            end
        end
    end

    SevenSegDecoder u_seven_seg (
        .clk (clk_cpu),
        .data(seven_seg_data),
        .seg (seg),
        .an  (an)
    );

    RISCV_MMC u_cpu (
        .clk           (clk_cpu),
        .rst           (!btnCpuReset),
        .instr         (instr),
        .mem_read_data (mem_read_data),
        .mem_read      (mem_read),
        .mem_write     (mem_we),
        .PC            (PC),
        .alu_result    (mem_addr),
        .mem_write_data(mem_write_data)
    );

endmodule
