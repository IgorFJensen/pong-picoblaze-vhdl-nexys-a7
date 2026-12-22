-- Texto: placar, logo, regras e game over
library ieee;
use ieee.std_logic_1164.ALL;
use ieee.numeric_std.ALL;
entity pong_text is
   port(
      clk, reset: in std_logic;
      pixel_x, pixel_y: in std_logic_vector(9 downto 0);
      p1_dig0, p1_dig1: in std_logic_vector(3 downto 0);
      p2_dig0, p2_dig1: in std_logic_vector(3 downto 0);
      text_on: out std_logic_vector(3 downto 0);
      text_rgb: out std_logic_vector(11 downto 0)
   );
end pong_text;

architecture arch of pong_text is
   signal pix_x, pix_y: unsigned(9 downto 0);
   signal rom_addr: std_logic_vector(10 downto 0);
   signal char_addr, char_addr_s, char_addr_l, char_addr_r,
          char_addr_o: std_logic_vector(6 downto 0);
   signal row_addr, row_addr_s, row_addr_l,row_addr_r,
          row_addr_o: std_logic_vector(3 downto 0);
   signal bit_addr, bit_addr_s, bit_addr_l,bit_addr_r,
          bit_addr_o: std_logic_vector(2 downto 0);
   signal font_word: std_logic_vector(7 downto 0);
   signal font_bit: std_logic;
   signal score_on, logo_on, rule_on, over_on: std_logic;
   signal rule_rom_addr: unsigned(5 downto 0);
   type rule_rom_type is array (0 to 63) of
       std_logic_vector (6 downto 0);
   constant RULE_ROM: rule_rom_type :=
   (
      "1010000", -- P
      "0110001", -- 1
      "0111010", -- :
      "0000000", -- 
      "1000001", -- A
      "0111101", -- =
      "1110101", -- u
      "1110000", -- p
      "0000000", -- 
      "1000100", -- D
      "0111101", -- =
      "1100100", -- d
      "1101111", -- o
      "1110111", -- w
      "1101110", -- n
      "0000000", -- 
      "1010000", -- P
      "0110010", -- 2
      "0111010", -- :
      "0000000", -- 
      "1110100", -- t
      "1101001", -- i
      "1101100", -- l
      "1110100", -- t
      "0000000", -- 
      "1100010", -- b
      "1101111", -- o
      "1100001", -- a
      "1110010", -- r
      "1100100", -- d
      "0000000", -- 
      "0000000", -- 
      "1000110", -- F
      "1101001", -- i
      "1110010", -- r
      "1110011", -- s
      "1110100", -- t
      "0000000", -- 
      "1110100", -- t
      "1101111", -- o
      "0000000", -- 
      "0110001", -- 1
      "0110000", -- 0
      "0000000", -- 
      "1110111", -- w
      "1101001", -- i
      "1101110", -- n
      "1110011", -- s
      "1000010", -- B
      "1110100", -- t
      "1101110", -- n
      "0000000", -- 
      "0111101", -- =
      "0000000", -- 
      "1101110", -- n
      "1100101", -- e
      "1110111", -- w
      "0000000", -- 
      "1100111", -- g
      "1100001", -- a
      "1101101", -- m
      "1100101", -- e
      "0000000", -- 
      "0000000"  -- 
   );
begin
   pix_x <= unsigned(pixel_x);
   pix_y <= unsigned(pixel_y);
   font_unit: entity work.font_rom
      port map(clk=>clk, addr=>rom_addr, data=>font_word);

   score_on <=
      '1' when pix_y(9 downto 5)=0 and
               pix_x(9 downto 4)<16 else
      '0';
   row_addr_s <= std_logic_vector(pix_y(4 downto 1));
   bit_addr_s <= std_logic_vector(pix_x(3 downto 1));
   with pix_x(7 downto 4) select
     char_addr_s <=
        "1010000" when "0000",
        "0110001" when "0001",
        "0111010" when "0010",
        "011" & p1_dig1 when "0011",
        "011" & p1_dig0 when "0100",
        "1010000" when "1011",
        "0110010" when "1100",
        "0111010" when "1101",
        "011" & p2_dig1 when "1110",
        "011" & p2_dig0 when "1111",
        "0000000" when others;

   logo_on <=
      '1' when pix_y(9 downto 7)=2 and
         (3<= pix_x(9 downto 6) and pix_x(9 downto 6)<=6) else
      '0';
   row_addr_l <= std_logic_vector(pix_y(6 downto 3));
   bit_addr_l <= std_logic_vector(pix_x(5 downto 3));
   with pix_x(8 downto 6) select
     char_addr_l <=
        "1010000" when "011",
        "1001111" when "100",
        "1001110" when "101",
        "1000111" when others;
   rule_on <= '1' when pix_x(9 downto 7) = "010" and
                       pix_y(9 downto 6)=  "0010"  else
              '0';
   row_addr_r <= std_logic_vector(pix_y(3 downto 0));
   bit_addr_r <= std_logic_vector(pix_x(2 downto 0));
   rule_rom_addr <= pix_y(5 downto 4) & pix_x(6 downto 3);
   char_addr_r <= RULE_ROM(to_integer(rule_rom_addr));
   over_on <=
      '1' when pix_y(9 downto 6)=3 and
         5<= pix_x(9 downto 5) and pix_x(9 downto 5)<=13 else
      '0';
   row_addr_o <= std_logic_vector(pix_y(5 downto 2));
   bit_addr_o <= std_logic_vector(pix_x(4 downto 2));
   with pix_x(8 downto 5) select
     char_addr_o <=
        "1000111" when "0101",
        "1100001" when "0110",
        "1101101" when "0111",
        "1100101" when "1000",
        "0000000" when "1001",
        "1001111" when "1010",
        "1110110" when "1011",
        "1100101" when "1100",
        "1110010" when others;
   process(score_on,logo_on,rule_on,pix_x,pix_y,font_bit,
           char_addr_s,char_addr_l,char_addr_r,char_addr_o,
           row_addr_s,row_addr_l,row_addr_r,row_addr_o,
           bit_addr_s,bit_addr_l,bit_addr_r,bit_addr_o)
   begin
      text_rgb <= "111111110000";
      if score_on='1' then
         char_addr <= char_addr_s;
         row_addr <= row_addr_s;
         bit_addr <= bit_addr_s;
         if font_bit='1' then
            text_rgb <= "000000001111";
         end if;
      elsif rule_on='1' then
         char_addr <= char_addr_r;
         row_addr <= row_addr_r;
         bit_addr <= bit_addr_r;
         if font_bit='1' then
            text_rgb <= "000000001111";
         end if;
      elsif logo_on='1' then
         char_addr <= char_addr_l;
         row_addr <= row_addr_l;
         bit_addr <= bit_addr_l;
         if font_bit='1' then
            text_rgb <= "000011111111";
         end if;
      else
         char_addr <= char_addr_o;
         row_addr <= row_addr_o;
         bit_addr <= bit_addr_o;
         if font_bit='1' then
            text_rgb <= "000000001111";
         end if;
      end if;
   end process;
   text_on <= score_on & logo_on & rule_on & over_on;
   rom_addr <= char_addr & row_addr;
   font_bit <= font_word(to_integer(unsigned(not bit_addr)));
end arch;