-- Le os eixos X e Y do ADXL362 (8 bits, com sinal)
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity accel_ctrl is
   port(
      clk, reset : in  std_logic;
      acl_miso   : in  std_logic;
      acl_mosi   : out std_logic;
      acl_sclk   : out std_logic;
      acl_ss_n   : out std_logic;
      accel_x    : out std_logic_vector(7 downto 0);
      accel_y    : out std_logic_vector(7 downto 0)
   );
end accel_ctrl;

architecture arch of accel_ctrl is
   constant DVSR_SPI : std_logic_vector(15 downto 0) :=
                       std_logic_vector(to_unsigned(124, 16));
   constant POWERUP_CNT : unsigned(23 downto 0) := to_unsigned(1000000, 24);
   constant GAP_CNT     : unsigned(23 downto 0) := to_unsigned(100000, 24);

   constant WR_CMD       : std_logic_vector(7 downto 0) := x"0A";
   constant RD_CMD       : std_logic_vector(7 downto 0) := x"0B";
   constant POWER_CTL    : std_logic_vector(7 downto 0) := x"2D";
   constant MEASURE_MODE : std_logic_vector(7 downto 0) := x"02";
   constant XDATA_ADDR   : std_logic_vector(7 downto 0) := x"08";

   type state_type is (power_up,
                       w_cmd, w_cmd_wait, w_addr, w_addr_wait, w_data, w_data_wait,
                       gap,
                       r_cmd, r_cmd_wait, r_addr, r_addr_wait,
                       r_x, r_x_wait, r_y, r_y_wait);
   signal state_reg, state_next : state_type;
   signal cnt_reg, cnt_next     : unsigned(23 downto 0);
   signal ss_n_reg, ss_n_next   : std_logic;
   signal x_reg, x_next         : std_logic_vector(7 downto 0);
   signal y_reg, y_next         : std_logic_vector(7 downto 0);

   signal spi_start, spi_ready, spi_done_tick : std_logic;
   signal spi_din, spi_dout : std_logic_vector(7 downto 0);
   constant ZERO : std_logic := '0';
begin
   spi_unit: entity work.spi(arch)
      port map(
         clk => clk, reset => reset,
         din => spi_din, dvsr => DVSR_SPI, start => spi_start,
         cpol => ZERO, cpha => ZERO,
         dout => spi_dout,
         spi_done_tick => spi_done_tick, ready => spi_ready,
         sclk => acl_sclk, miso => acl_miso, mosi => acl_mosi
      );

   process(clk, reset)
   begin
      if reset = '1' then
         state_reg <= power_up;
         cnt_reg   <= (others => '0');
         ss_n_reg  <= '1';
         x_reg     <= (others => '0');
         y_reg     <= (others => '0');
      elsif (clk'event and clk = '1') then
         state_reg <= state_next;
         cnt_reg   <= cnt_next;
         ss_n_reg  <= ss_n_next;
         x_reg     <= x_next;
         y_reg     <= y_next;
      end if;
   end process;

   process(state_reg, cnt_reg, ss_n_reg, x_reg, y_reg,
           spi_ready, spi_done_tick, spi_dout)
   begin
      state_next <= state_reg;
      cnt_next   <= cnt_reg;
      ss_n_next  <= ss_n_reg;
      x_next     <= x_reg;
      y_next     <= y_reg;
      spi_start  <= '0';
      spi_din    <= (others => '0');
      case state_reg is
         when power_up =>
            if cnt_reg = POWERUP_CNT then
               cnt_next   <= (others => '0');
               ss_n_next  <= '0';
               state_next <= w_cmd;
            else
               cnt_next <= cnt_reg + 1;
            end if;
         when w_cmd =>
            if spi_ready = '1' then
               spi_din <= WR_CMD; spi_start <= '1';
               state_next <= w_cmd_wait;
            end if;
         when w_cmd_wait =>
            if spi_done_tick = '1' then state_next <= w_addr; end if;
         when w_addr =>
            if spi_ready = '1' then
               spi_din <= POWER_CTL; spi_start <= '1';
               state_next <= w_addr_wait;
            end if;
         when w_addr_wait =>
            if spi_done_tick = '1' then state_next <= w_data; end if;
         when w_data =>
            if spi_ready = '1' then
               spi_din <= MEASURE_MODE; spi_start <= '1';
               state_next <= w_data_wait;
            end if;
         when w_data_wait =>
            if spi_done_tick = '1' then
               ss_n_next  <= '1';
               cnt_next   <= (others => '0');
               state_next <= gap;
            end if;
         when gap =>
            if cnt_reg = GAP_CNT then
               cnt_next   <= (others => '0');
               ss_n_next  <= '0';
               state_next <= r_cmd;
            else
               cnt_next <= cnt_reg + 1;
            end if;
         when r_cmd =>
            if spi_ready = '1' then
               spi_din <= RD_CMD; spi_start <= '1';
               state_next <= r_cmd_wait;
            end if;
         when r_cmd_wait =>
            if spi_done_tick = '1' then state_next <= r_addr; end if;
         when r_addr =>
            if spi_ready = '1' then
               spi_din <= XDATA_ADDR; spi_start <= '1';
               state_next <= r_addr_wait;
            end if;
         when r_addr_wait =>
            if spi_done_tick = '1' then state_next <= r_x; end if;
         when r_x =>
            if spi_ready = '1' then
               spi_start <= '1';
               state_next <= r_x_wait;
            end if;
         when r_x_wait =>
            if spi_done_tick = '1' then
               x_next     <= spi_dout;
               state_next <= r_y;
            end if;
         when r_y =>
            if spi_ready = '1' then
               spi_start <= '1';
               state_next <= r_y_wait;
            end if;
         when r_y_wait =>
            if spi_done_tick = '1' then
               y_next     <= spi_dout;
               ss_n_next  <= '1';
               cnt_next   <= (others => '0');
               state_next <= gap;
            end if;
      end case;
   end process;

   acl_ss_n <= ss_n_reg;
   accel_x  <= x_reg;
   accel_y  <= y_reg;
end arch;
