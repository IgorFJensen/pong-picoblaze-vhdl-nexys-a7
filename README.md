# PicoBlaze Pong in VHDL (Nexys A7)

Two-player Pong on the Nexys A7-100T FPGA board, with VGA output.

- **Player 1:** USB keyboard (A up, D down)
- **Player 2:** on-board accelerometer (tilt the board)
- **PicoBlaze (KCPSM6):** reads the keyboard and the accelerometer, computes the paddle speeds and shows the score on the 7-segment display
- First to 10 points wins. `btn(0)` or `btn(1)` starts a game.

## Files
- `src/`: VHDL sources and the PicoBlaze program (`pong_ctrl.psm`, already assembled into `pong_rom.vhd`)
- `constrs/`: Nexys A7 pin constraints

## How to build
1. Download PicoBlaze (KCPSM6) from AMD/Xilinx and copy `kcpsm6.vhd` into `src/`. It is not included here because of its license.
2. In Vivado, create a project for `xc7a100tcsg324-1` and add the `.vhd` files from `src/` and the `.xdc` from `constrs/`. The top module is `pong_top`.
3. Generate the bitstream and program the board.

Based on the examples from *FPGA Prototyping by VHDL Examples* (Pong P. Chu).
