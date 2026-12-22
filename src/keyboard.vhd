-- Teclado PS2: junta os prefixos E0/F0 com o codigo da tecla
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity keyboard is
   port(
      clk, reset : in  std_logic;
      ps2d, ps2c : in  std_logic;
      done_tick  : out std_logic;
      press      : out std_logic;
      ext        : out std_logic;
      make_code  : out std_logic_vector(7 downto 0)
   );
end keyboard;

architecture arch of keyboard is
   constant BRK : std_logic_vector(7 downto 0) := "11110000";
   constant EXT_CODE : std_logic_vector(7 downto 0) := "11100000";
   constant PAUSE : std_logic_vector(7 downto 0) := "11100001";
   type statetype is (wait_code, get_ext, get_brk, get_ext_brk);
   signal state_reg, state_next : statetype;
   signal scan_out              : std_logic_vector(7 downto 0);
   signal scan_done_tick        : std_logic;
   signal code_reg, code_next   : std_logic_vector(7 downto 0);
   signal press_reg, press_next : std_logic;
   signal ext_reg, ext_next     : std_logic;
   signal done_reg, done_next   : std_logic;
begin
   ps2_rx_unit : entity work.ps2rx(arch)
      port map(
         clk => clk, reset => reset, rx_en => '1',
         ps2d => ps2d, ps2c => ps2c,
         rx_done_tick => scan_done_tick, rx_idle => open,
         dout => scan_out
      );

   process(clk, reset)
   begin
      if reset = '1' then
         state_reg <= wait_code;
         code_reg  <= (others => '0');
         press_reg <= '0';
         ext_reg   <= '0';
         done_reg  <= '0';
      elsif (clk'event and clk = '1') then
         state_reg <= state_next;
         code_reg  <= code_next;
         press_reg <= press_next;
         ext_reg   <= ext_next;
         done_reg  <= done_next;
      end if;
   end process;

   process(state_reg, scan_done_tick, scan_out, code_reg, press_reg, ext_reg)
   begin
      state_next <= state_reg;
      code_next  <= code_reg;
      press_next <= press_reg;
      ext_next   <= ext_reg;
      done_next  <= '0';
      case state_reg is
         when wait_code =>
            if scan_done_tick = '1' then
               if scan_out = EXT_CODE then
                  state_next <= get_ext;
               elsif scan_out = BRK then
                  state_next <= get_brk;
               elsif scan_out /= PAUSE then
                  code_next  <= scan_out;
                  press_next <= '1';
                  ext_next   <= '0';
                  done_next  <= '1';
               end if;
            end if;
         when get_ext =>
            if scan_done_tick = '1' then
               if scan_out = BRK then
                  state_next <= get_ext_brk;
               elsif scan_out /= EXT_CODE then
                  code_next  <= scan_out;
                  press_next <= '1';
                  ext_next   <= '1';
                  done_next  <= '1';
                  state_next <= wait_code;
               end if;
            end if;
         when get_brk =>
            if scan_done_tick = '1' then
               code_next  <= scan_out;
               press_next <= '0';
               ext_next   <= '0';
               done_next  <= '1';
               state_next <= wait_code;
            end if;
         when get_ext_brk =>
            if scan_done_tick = '1' then
               code_next  <= scan_out;
               press_next <= '0';
               ext_next   <= '1';
               done_next  <= '1';
               state_next <= wait_code;
            end if;
      end case;
   end process;

   done_tick <= done_reg;
   make_code <= code_reg;
   press     <= press_reg;
   ext       <= ext_reg;
end arch;
