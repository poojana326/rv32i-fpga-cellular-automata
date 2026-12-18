`timescale 1ns / 1ps

module tb_riscv_selfcheck;

    logic        clk = 1'b0;
    logic        btnCpuReset;
    logic        btnC, btnU, btnL, btnR, btnD;
    logic [15:0] sw;
    logic [15:0] led;
    logic [6:0]  seg;
    logic [7:0]  an;

    // 100 MHz clock (10 ns period)
    always #5 clk = ~clk;

    TOP_MMC #(
        .SIMULATION(1'b1),
        .IROM_FILE ("AA_IROM.mem"),
        .DMEM_FILE ("AA_DMEM.mem")
    ) dut (
        .clk        (clk),
        .btnCpuReset(btnCpuReset),
        .btnC       (btnC),
        .btnU       (btnU),
        .btnL       (btnL),
        .btnR       (btnR),
        .btnD       (btnD),
        .sw         (sw),
        .led        (led),
        .seg        (seg),
        .an         (an)
    );

    // Wait for N CPU clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    initial begin
        $display("=== Starting End-to-End RV32I SoC & Cellular Automaton Self-Checking TB ===");

        // 1. Initialize inputs: seed = 16'h0001 (Rule 0 = Wolfram Rule 30 via sw[15:14]=2'b00)
        btnCpuReset = 1'b0; // Active-low reset asserted
        btnC        = 1'b0;
        btnU        = 1'b0;
        btnL        = 1'b0;
        btnR        = 1'b0;
        btnD        = 1'b0;
        sw          = 16'h0001;

        wait_cycles(4);
        btnCpuReset = 1'b1; // Release reset

        // Allow CPU to boot and complete initial MMIO LED & 7-segment write
        wait_cycles(80);
        assert (led === 16'h0001)
            $display("[PASS] Boot seed loaded to MMIO LEDs: 0x%04h", led);
        else
            $fatal(1, "[FAIL] Expected initial LED=0x0001, got 0x%04h", led);

        // 2. Trigger single-step generation via btnU rising edge
        // Under Wolfram Rule 30 with 16-bit toroidal wrap-around:
        // Seed 0x0001 (bit 0 = 1) activates bits 15, 1, and 0 -> 0x8003
        btnU = 1'b1;
        wait_cycles(400);
        btnU = 1'b0;
        wait_cycles(60);

        assert (led === 16'h8003)
            $display("[PASS] Generation 1 (Rule 30 toroidal wrap) verified on LEDs: 0x%04h", led);
        else
            $fatal(1, "[FAIL] Expected Generation 1 LED=0x8003, got 0x%04h", led);

        assert (dut.seven_seg_data === 32'h0000_0001)
            $display("[PASS] MMIO 7-Segment register updated (Rule 0, Gen 1): 0x%08h", dut.seven_seg_data);
        else
            $fatal(1, "[FAIL] Expected 7-Seg=0x00000001, got 0x%08h", dut.seven_seg_data);

        // 3. Cycle rule selector via btnR rising edge (Rule 0 -> Rule 1)
        btnR = 1'b1;
        wait_cycles(80);
        btnR = 1'b0;
        wait_cycles(60);

        assert (dut.seven_seg_data === 32'h0000_1001)
            $display("[PASS] Rule selector cycled to Rule 1 on 7-Segment MMIO: 0x%08h", dut.seven_seg_data);
        else
            $fatal(1, "[FAIL] Expected 7-Seg=0x00001001, got 0x%08h", dut.seven_seg_data);

        $display("=== ALL END-TO-END SOC & FIRMWARE ASSERTIONS PASSED ===");
        $finish;
    end

endmodule
