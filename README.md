# Pong com PicoBlaze em VHDL (Nexys A7)

Pong para 2 jogadores na FPGA Nexys A7-100T, com imagem na saída VGA.

- **Jogador 1:** teclado USB (A sobe, D desce)
- **Jogador 2:** acelerômetro da placa (inclinar a placa)
- **PicoBlaze (KCPSM6):** lê o teclado e o acelerômetro, calcula a velocidade das raquetes e mostra o placar no display de 7 segmentos
- Vence quem fizer 10 pontos. `btn(0)` ou `btn(1)` inicia a partida.

## Arquivos
- `src/`: código VHDL e programa do PicoBlaze (`pong_ctrl.psm`, já montado em `pong_rom.vhd`)
- `constrs/`: pinos da Nexys A7

## Como usar
1. Baixe o PicoBlaze (KCPSM6) no site da AMD/Xilinx e copie o `kcpsm6.vhd` para `src/`. Ele não está no repositório por causa da licença.
2. No Vivado, crie um projeto para `xc7a100tcsg324-1`, adicione os `.vhd` de `src/` e o `.xdc` de `constrs/`. O top é `pong_top`.
3. Gere o bitstream e grave na placa.

Baseado nos exemplos do livro *FPGA Prototyping by VHDL Examples* (Pong P. Chu).
