-- Two-player Pong: keyboard (P1) vs. accelerometer (P2) with PicoBlaze
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity pong_top is
   port(
      clk, reset: in std_logic;
      btn: in std_logic_vector (1 downto 0);
      ps2d, ps2c: in std_logic;
      acl_miso: in std_logic;
      acl_mosi, acl_sclk, acl_ss_n: out std_logic;
      hsync, vsync: out std_logic;
      rgb: out std_logic_vector (11 downto 0);
      an: out std_logic_vector(7 downto 0);
      sseg: out std_logic_vector(7 downto 0);
      led: out std_logic_vector(10 downto 0)
   );
end pong_top;

architecture arch of pong_top is
   constant ACCEL_USE_X : boolean := false;
   constant ACCEL_INVERT: boolean := false;
   constant WIN_MINUS_1 : std_logic_vector(3 downto 0) := "1001"; -- 10 points

   type state_type is (newgame, play, newball, over);
   signal video_on, pixel_tick: std_logic;
   signal pixel_x, pixel_y: std_logic_vector (9 downto 0);
   signal graph_on, gra_still, miss_l, miss_r: std_logic;
   signal text_on: std_logic_vector(3 downto 0);
   signal graph_rgb, text_rgb: std_logic_vector(11 downto 0);
   signal rgb_reg, rgb_next: std_logic_vector(11 downto 0);
   signal state_reg, state_next: state_type;
   signal p1_dig0, p1_dig1, p2_dig0, p2_dig1: std_logic_vector(3 downto 0);
   signal p1_inc, p2_inc, d_clr: std_logic;
   signal timer_tick, timer_start, timer_up: std_logic;
   signal v_left_reg, v_right_reg: std_logic_vector(7 downto 0);
   signal kb_done_tick, kb_press, kb_ext: std_logic;
   signal kb_code: std_logic_vector(7 downto 0);
   signal kb_flag_reg, kb_flag_next, clr_kb_flag: std_logic;
   signal accel_x, accel_y, accel_sel, accel_val: std_logic_vector(7 downto 0);
   signal ds3_reg, ds2_reg, ds1_reg, ds0_reg: std_logic_vector(7 downto 0);
   signal in3, in2, in1, in0: std_logic_vector(7 downto 0);
   -- KCPSM6/ROM signals
   signal address : std_logic_vector(11 downto 0);
   signal instruction : std_logic_vector(17 downto 0);
   signal bram_enable : std_logic;
   signal in_port : std_logic_vector(7 downto 0);
   signal out_port : std_logic_vector(7 downto 0);
   signal port_id : std_logic_vector(7 downto 0);
   signal write_strobe : std_logic;
   signal k_write_strobe : std_logic;
   signal read_strobe : std_logic;
   signal interrupt : std_logic;
   signal kcpsm6_sleep : std_logic;
   signal kcpsm6_reset : std_logic;
   signal rdl : std_logic;
begin
   vga_sync_unit: entity work.vga_sync
      port map(clk=>clk, reset=>reset,
               hsync=>hsync, vsync=>vsync,
               pixel_x=>pixel_x, pixel_y=>pixel_y,
               video_on=>video_on, p_tick=>pixel_tick);
   text_unit: entity work.pong_text
      port map(clk=>clk, reset=>reset,
               pixel_x=>pixel_x, pixel_y=>pixel_y,
               p1_dig0=>p1_dig0, p1_dig1=>p1_dig1,
               p2_dig0=>p2_dig0, p2_dig1=>p2_dig1,
               text_on=>text_on, text_rgb=>text_rgb);
   graph_unit: entity work.pong_graph
      port map(clk=>clk, reset=>reset,
               v_left=>v_left_reg, v_right=>v_right_reg,
               pixel_x=>pixel_x, pixel_y=>pixel_y,
               gra_still=>gra_still, miss_l=>miss_l, miss_r=>miss_r,
               graph_on=>graph_on, rgb=>graph_rgb);
   timer_tick <=  -- 60 Hz tick
      '1' when pixel_x="0000000000" and
               pixel_y="0000000000" else
      '0';
   timer_unit: entity work.timer
      port map(clk=>clk, reset=>reset,
               timer_tick=>timer_tick,
               timer_start=>timer_start,
               timer_up=>timer_up);
   p1_counter_unit: entity work.m100_counter
      port map(clk=>clk, reset=>reset,
               d_inc=>p1_inc, d_clr=>d_clr,
               dig0=>p1_dig0, dig1=>p1_dig1);
   p2_counter_unit: entity work.m100_counter
      port map(clk=>clk, reset=>reset,
               d_inc=>p2_inc, d_clr=>d_clr,
               dig0=>p2_dig0, dig1=>p2_dig1);

   kb_unit: entity work.keyboard
      port map(clk=>clk, reset=>reset, ps2d=>ps2d, ps2c=>ps2c,
               done_tick=>kb_done_tick, press=>kb_press,
               ext=>kb_ext, make_code=>kb_code);
   accel_unit: entity work.accel_ctrl
      port map(clk=>clk, reset=>reset,
               acl_miso=>acl_miso, acl_mosi=>acl_mosi,
               acl_sclk=>acl_sclk, acl_ss_n=>acl_ss_n,
               accel_x=>accel_x, accel_y=>accel_y);
   accel_sel <= accel_x when ACCEL_USE_X else accel_y;
   accel_val <= accel_sel when not ACCEL_INVERT else
                x"7F" when accel_sel = x"80" else
                std_logic_vector(-signed(accel_sel));
   led <= "000" & accel_sel;

   -- 7-segment display
   in3 <= ds3_reg(7) & ds3_reg(0) & ds3_reg(1) & ds3_reg(2) &
          ds3_reg(3) & ds3_reg(4) & ds3_reg(5) & ds3_reg(6);
   in2 <= ds2_reg(7) & ds2_reg(0) & ds2_reg(1) & ds2_reg(2) &
          ds2_reg(3) & ds2_reg(4) & ds2_reg(5) & ds2_reg(6);
   in1 <= ds1_reg(7) & ds1_reg(0) & ds1_reg(1) & ds1_reg(2) &
          ds1_reg(3) & ds1_reg(4) & ds1_reg(5) & ds1_reg(6);
   in0 <= ds0_reg(7) & ds0_reg(0) & ds0_reg(1) & ds0_reg(2) &
          ds0_reg(3) & ds0_reg(4) & ds0_reg(5) & ds0_reg(6);
   disp_unit: entity work.disp_mux
      port map(clk=>clk, reset=>'0',
               in3=>in3, in2=>in2, in1=>in1, in0=>in0,
               an=>an(3 downto 0), sseg=>sseg);
   an(7 downto 4) <= "1111";

   -- PicoBlaze
   processor: entity work.kcpsm6
      generic map(hwbuild => X"00",
                  interrupt_vector => X"3FF",
                  scratch_pad_memory_size => 64)
      port map(address => address,
               instruction => instruction,
               bram_enable => bram_enable,
               port_id => port_id,
               write_strobe => write_strobe,
               k_write_strobe => k_write_strobe,
               out_port => out_port,
               read_strobe => read_strobe,
               in_port => in_port,
               interrupt => interrupt,
               interrupt_ack => open,
               sleep => kcpsm6_sleep,
               reset => kcpsm6_reset,
               clk => clk);
   program_rom: entity work.pong_rom
      generic map(C_FAMILY => "7S",
                  C_RAM_SIZE_KWORDS => 2,
                  C_JTAG_LOADER_ENABLE => 0)
      port map(address => address,
               instruction => instruction,
               enable => bram_enable,
               rdl => rdl,
               clk => clk);
   kcpsm6_sleep <= '0';
   kcpsm6_reset <= reset or rdl;
   interrupt <= '0';

   -- outputs: 00 left speed, 01 right speed, 02-05 display
   process(clk, reset)
   begin
      if reset='1' then
         v_left_reg  <= (others=>'0');
         v_right_reg <= (others=>'0');
         ds0_reg <= (others=>'1');
         ds1_reg <= (others=>'1');
         ds2_reg <= (others=>'1');
         ds3_reg <= (others=>'1');
      elsif (clk'event and clk='1') then
         if write_strobe='1' then
            case port_id(2 downto 0) is
               when "000" => v_left_reg  <= out_port;
               when "001" => v_right_reg <= out_port;
               when "010" => ds0_reg <= out_port;
               when "011" => ds1_reg <= out_port;
               when "100" => ds2_reg <= out_port;
               when "101" => ds3_reg <= out_port;
               when others =>
            end case;
         end if;
      end if;
   end process;

   -- inputs: 00 keyboard status, 01 key code, 02 accel, 03/04 score
   process(clk, reset)
   begin
      if reset='1' then
         kb_flag_reg <= '0';
      elsif (clk'event and clk='1') then
         kb_flag_reg <= kb_flag_next;
      end if;
   end process;
   kb_flag_next <= '1' when kb_done_tick='1' else
                   '0' when clr_kb_flag='1' else
                   kb_flag_reg;
   clr_kb_flag <= '1' when read_strobe='1' and
                           port_id(2 downto 0)="001" else
                  '0';
   process(port_id, kb_flag_reg, kb_press, kb_ext, kb_code,
           accel_val, p1_dig1, p1_dig0, p2_dig1, p2_dig0)
   begin
      case port_id(2 downto 0) is
         when "000" => in_port <= "00000" & kb_ext & kb_press & kb_flag_reg;
         when "001" => in_port <= kb_code;
         when "010" => in_port <= accel_val;
         when "011" => in_port <= p1_dig1 & p1_dig0;
         when "100" => in_port <= p2_dig1 & p2_dig0;
         when others => in_port <= (others=>'0');
      end case;
   end process;

   -- game FSM
   process (clk,reset)
   begin
      if reset='1' then
         state_reg <= newgame;
         rgb_reg <= (others=>'0');
      elsif (clk'event and clk='1') then
         state_reg <= state_next;
         if (pixel_tick='1') then
           rgb_reg <= rgb_next;
         end if;
      end if;
   end process;
   process(btn,miss_l,miss_r,timer_up,state_reg,
           p1_dig1,p1_dig0,p2_dig1,p2_dig0)
   begin
      gra_still <= '1';
      timer_start <='0';
      p1_inc <= '0';
      p2_inc <= '0';
      d_clr <= '0';
      state_next <= state_reg;
      case state_reg is
         when newgame =>
            if (btn /= "00") then
               d_clr <= '1';
               state_next <= play;
            end if;
         when play =>
            gra_still <= '0';
            if miss_l='1' then
               p2_inc <= '1';
               timer_start <= '1';
               if p2_dig1="0000" and p2_dig0=WIN_MINUS_1 then
                  state_next <= over;
               else
                  state_next <= newball;
               end if;
            elsif miss_r='1' then
               p1_inc <= '1';
               timer_start <= '1';
               if p1_dig1="0000" and p1_dig0=WIN_MINUS_1 then
                  state_next <= over;
               else
                  state_next <= newball;
               end if;
            end if;
         when newball =>
            if timer_up='1' then
              state_next <= play;
            end if;
         when over =>
            if timer_up='1' then
                state_next <= newgame;
            end if;
       end case;
   end process;
   -- rgb multiplexing circuit
   process(state_reg,video_on,graph_on,graph_rgb,
           text_on,text_rgb)
   begin
      if video_on='0' then
         rgb_next <= "000000000000";
      else
         if (text_on(3)='1') or
            (state_reg=newgame and text_on(1)='1') or
            (state_reg=over and text_on(0)='1') then
            rgb_next <= text_rgb;
         elsif graph_on='1'  then
           rgb_next <= graph_rgb;
         elsif text_on(2)='1'  then
           rgb_next <= text_rgb;
         else
           rgb_next <= "111111110000";
         end if;
      end if;
   end process;
   rgb <= rgb_reg;
end arch;
