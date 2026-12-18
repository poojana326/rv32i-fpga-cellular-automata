# ==============================================================================
# Interactive 16-Cell 1D Cellular Automaton Game (RV32I Assembly)
# Target: Custom Single-Cycle RV32I SoC on Nexys 4 (Artix-7 FPGA)
#
# Memory Map:
#   0x2000 - 0x207C : 4 Wolfram Rule Lookup Tables in DMEM (8 words x 4 bytes each)
#                     Rule 0 (0x2000): Rule 30  (chaotic / pseudo-random)
#                     Rule 1 (0x2020): Rule 170 (leftward shift wave)
#                     Rule 2 (0x2040): Rule 110 (Turing-complete structures)
#                     Rule 3 (0x2060): Rule 56  (glider propagation)
#   0x2400          : MMIO LEDs      (16-bit live cellular state)
#   0x2404          : MMIO Switches  (16-bit seed; sw[15:14] selects initial rule)
#   0x2408          : MMIO Buttons   ({btnC, btnU, btnL, btnR, btnD})
#   0x2418          : MMIO 7-Segment ({rule_id[3:0] << 12 | generation_count[11:0]})
# ==============================================================================

.text
.globl _start

_start:
    # Initialize MMIO & Data Memory base pointers
    addi s0, zero, 2
    slli s0, s0, 12
    addi s0, s0, 0x400          # s0 = 0x2400 (LED_ADDRESS)
    addi s1, s0, 4              # s1 = 0x2404 (SW_ADDRESS)
    addi s2, s0, 8              # s2 = 0x2408 (BTN_ADDRESS)
    addi s3, s0, 24             # s3 = 0x2418 (SS_ADDRESS)
    addi s4, zero, 2
    slli s4, s4, 12             # s4 = 0x2000 (DMEM Rule LUT base)

    # Load initial seed & rule index from slide switches
    lw   s6, 0(s1)              # s6 = initial 16-cell seed from sw[15:0]
    srli s11, s6, 14
    andi s11, s11, 3            # s11 = initial rule index (0..3) from sw[15:14]
    slli s5, s11, 5
    add  s5, s4, s5             # s5 = &DMEM[rule_index * 8]

    addi s7, zero, 0            # s7  = generation counter
    addi s8, zero, 0            # s8  = auto-play enable (0=paused, 1=running)
    addi s9, zero, 0            # s9  = auto-play software delay timer
    addi s10, zero, 0           # s10 = previous button state (for rising-edge detect)

main_loop:
    # Rising-edge button detection: rising = btn_now & ~btn_prev
    lw   t0, 0(s2)
    xori t1, s10, -1
    and  t1, t0, t1             # t1 = newly pressed buttons
    add  s10, t0, zero          # update btn_prev
    addi t2, zero, 0            # t2 = step_trigger flag for this iteration

    # [btnD / bit 0]: Reload 16-bit seed from switches & reset generation counter
    andi t3, t1, 1
    beq  t3, zero, check_btnR
    lw   s6, 0(s1)
    addi s7, zero, 0

check_btnR:
    # [btnR / bit 1]: Cycle through the 4 cellular automaton rules ((rule + 1) & 3)
    andi t3, t1, 2
    beq  t3, zero, check_btnL
    addi s11, s11, 1
    andi s11, s11, 3
    slli s5, s11, 5
    add  s5, s4, s5

check_btnL:
    # [btnL / bit 2]: Toggle auto-play / pause (s8 = 1 - s8)
    andi t3, t1, 4
    beq  t3, zero, check_btnU
    addi t4, zero, 1
    sub  s8, t4, s8

check_btnU:
    # [btnU / bit 3]: Single-step one generation
    andi t3, t1, 8
    beq  t3, zero, check_btnC
    addi t2, zero, 1

check_btnC:
    # [btnC / bit 4]: Full reset (reload seed + rule from sw[15:14] + clear gen count)
    andi t3, t1, 16
    beq  t3, zero, check_autoplay
    lw   s6, 0(s1)
    srli s11, s6, 14
    andi s11, s11, 3
    slli s5, s11, 5
    add  s5, s4, s5
    addi s7, zero, 0

check_autoplay:
    # If auto-play is enabled, increment timer up to 50,000 (0xC350) cycles per step
    beq  s8, zero, maybe_evolve
    addi s9, s9, 1
    addi t3, zero, 12
    slli t3, t3, 12
    addi t3, t3, 0x350          # t3 = 0xC350 (50,000)
    blt  s9, t3, maybe_evolve
    addi t2, zero, 1
    addi s9, zero, 0

maybe_evolve:
    beq  t2, zero, update_outputs

    # Compute next 16-cell generation with toroidal (wrap-around) boundary conditions
    addi a0, zero, 0            # a0 = next_state accumulator
    addi a1, zero, 0            # a1 = cell index i (0..15)
    addi a7, zero, 16

cell_loop:
    beq  a1, a7, commit_generation
    srl  a2, s6, a1
    andi a2, a2, 1              # a2 = center cell state[i]

    # Left neighbor: wrap i=0 -> bit 15, else bit (i - 1)
    bne  a1, zero, left_normal
    srli a3, s6, 15
    andi a3, a3, 1
    jal  zero, check_right
left_normal:
    addi a3, a1, -1
    srl  a3, s6, a3
    andi a3, a3, 1

check_right:
    # Right neighbor: wrap i=15 -> bit 0, else bit (i + 1)
    addi a4, zero, 15
    bne  a1, a4, right_normal
    andi a4, s6, 1
    jal  zero, lookup_rule
right_normal:
    addi a4, a1, 1
    srl  a4, s6, a4
    andi a4, a4, 1

lookup_rule:
    # 3-bit neighborhood index = (left << 2) | (center << 1) | right
    slli a3, a3, 2
    slli a2, a2, 1
    or   a5, a3, a2
    or   a5, a5, a4
    slli a5, a5, 2              # word byte offset
    add  a5, s5, a5
    lw   a5, 0(a5)              # look up rule output bit from DMEM
    beq  a5, zero, next_cell
    addi a6, zero, 1
    sll  a6, a6, a1
    or   a0, a0, a6

next_cell:
    addi a1, a1, 1
    jal  zero, cell_loop

commit_generation:
    add  s6, a0, zero           # update active 16-cell state
    addi s7, s7, 1              # increment generation counter

update_outputs:
    sw   s6, 0(s0)              # drive 16 user LEDs
    slli t3, s11, 12
    or   t3, t3, s7
    sw   t3, 0(s3)              # drive 7-segment display: [rule_id | gen_count]
    jal  zero, main_loop
