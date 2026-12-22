-- Listing 13.7 adaptado: duas raquetes e bola
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity pong_graph is
   port(
      clk, reset: std_logic;
      v_left, v_right: in std_logic_vector(7 downto 0);
      pixel_x,pixel_y: in std_logic_vector(9 downto 0);
      gra_still: in std_logic;
      graph_on, miss_l, miss_r: out std_logic;
      rgb: out std_logic_vector(11 downto 0)
   );
end pong_graph;

architecture arch of pong_graph is
   signal pix_x, pix_y: unsigned(9 downto 0);
   constant MAX_X: integer:=640;
   constant MAX_Y: integer:=480;
   constant BARL_X_L: integer:=32;
   constant BARL_X_R: integer:=35;
   constant BARR_X_L: integer:=600;
   constant BARR_X_R: integer:=603;
   constant BAR_Y_SIZE: integer:=72;
   constant BAR_Y_MAX: integer:=MAX_Y-BAR_Y_SIZE;
   signal barl_y_t, barl_y_b: unsigned(9 downto 0);
   signal barr_y_t, barr_y_b: unsigned(9 downto 0);
   signal barl_y_reg, barl_y_next: unsigned(9 downto 0);
   signal barr_y_reg, barr_y_next: unsigned(9 downto 0);
   constant BALL_SIZE: integer:=8;
   signal ball_x_l, ball_x_r: unsigned(9 downto 0);
   signal ball_y_t, ball_y_b: unsigned(9 downto 0);
   signal ball_x_reg, ball_x_next: unsigned(9 downto 0);
   signal ball_y_reg, ball_y_next: unsigned(9 downto 0);
   signal ball_vx_reg, ball_vx_next: unsigned(9 downto 0);
   signal ball_vy_reg, ball_vy_next: unsigned(9 downto 0);
   constant BALL_V_P: unsigned(9 downto 0)
            :=to_unsigned(2,10);
   constant BALL_V_N: unsigned(9 downto 0)
            :=unsigned(to_signed(-2,10));
   signal serve_reg, serve_next: std_logic;
   type rom_type is array (0 to 7) of
        std_logic_vector (7 downto 0);
   constant BALL_ROM: rom_type :=
   (
      "00111100", --   ****
      "01111110", --  ******
      "11111111", -- ********
      "11111111", -- ********
      "11111111", -- ********
      "11111111", -- ********
      "01111110", --  ******
      "00111100"  --   ****
   );
   signal rom_addr, rom_col: unsigned(2 downto 0);
   signal rom_data: std_logic_vector(7 downto 0);
   signal rom_bit: std_logic;
   signal barl_on, barr_on, sq_ball_on, rd_ball_on: std_logic;
   signal barl_rgb, barr_rgb, ball_rgb:
          std_logic_vector(11 downto 0);
   signal refr_tick: std_logic;
   constant BALL_FRAMES: integer := 3;
   constant BALL_MOVES : integer := 2;
   signal frame_cnt_reg, frame_cnt_next: unsigned(3 downto 0);
   signal ball_tick: std_logic;
   signal miss_l_i, miss_r_i: std_logic;

   function move_bar(y: unsigned(9 downto 0);
                     v: std_logic_vector(7 downto 0))
                     return unsigned is
      variable s: signed(11 downto 0);
   begin
      s := signed("00" & y) + resize(signed(v), 12);
      if s < 0 then
         return to_unsigned(0, 10);
      elsif s > BAR_Y_MAX then
         return to_unsigned(BAR_Y_MAX, 10);
      else
         return unsigned(s(9 downto 0));
      end if;
   end function;
begin
   process (clk,reset)
   begin
      if reset='1' then
         barl_y_reg <= (OTHERS=>'0');
         barr_y_reg <= (OTHERS=>'0');
         ball_x_reg <= (OTHERS=>'0');
         ball_y_reg <= (OTHERS=>'0');
         ball_vx_reg <= ("0000000100");
         ball_vy_reg <= ("0000000100");
         serve_reg <= '0';
         frame_cnt_reg <= (others=>'0');
      elsif (clk'event and clk='1') then
         barl_y_reg <= barl_y_next;
         barr_y_reg <= barr_y_next;
         ball_x_reg <= ball_x_next;
         ball_y_reg <= ball_y_next;
         ball_vx_reg <= ball_vx_next;
         ball_vy_reg <= ball_vy_next;
         serve_reg <= serve_next;
         frame_cnt_reg <= frame_cnt_next;
      end if;
   end process;
   pix_x <= unsigned(pixel_x);
   pix_y <= unsigned(pixel_y);
   refr_tick <= '1' when (pix_y=481) and (pix_x=0) else
                '0';
   frame_cnt_next <= (others=>'0') when refr_tick='1' and
                                        frame_cnt_reg=BALL_FRAMES-1 else
                     frame_cnt_reg + 1 when refr_tick='1' else
                     frame_cnt_reg;
   ball_tick <= '1' when refr_tick='1' and frame_cnt_reg < BALL_MOVES else
                '0';
   barl_y_t <= barl_y_reg;
   barl_y_b <= barl_y_t + BAR_Y_SIZE - 1;
   barl_on <=
      '1' when (BARL_X_L<=pix_x) and (pix_x<=BARL_X_R) and
               (barl_y_t<=pix_y) and (pix_y<=barl_y_b) else
      '0';
   barl_rgb <= "000000001111";
   barr_y_t <= barr_y_reg;
   barr_y_b <= barr_y_t + BAR_Y_SIZE - 1;
   barr_on <=
      '1' when (BARR_X_L<=pix_x) and (pix_x<=BARR_X_R) and
               (barr_y_t<=pix_y) and (pix_y<=barr_y_b) else
      '0';
   barr_rgb <= "000011110000";
   process(barl_y_reg,barr_y_reg,refr_tick,v_left,v_right,gra_still)
   begin
      barl_y_next <= barl_y_reg;
      barr_y_next <= barr_y_reg;
      if gra_still='1' then
         barl_y_next <= to_unsigned((MAX_Y-BAR_Y_SIZE)/2,10);
         barr_y_next <= to_unsigned((MAX_Y-BAR_Y_SIZE)/2,10);
      elsif refr_tick='1' then
         barl_y_next <= move_bar(barl_y_reg, v_left);
         barr_y_next <= move_bar(barr_y_reg, v_right);
      end if;
   end process;
   ball_x_l <= ball_x_reg;
   ball_y_t <= ball_y_reg;
   ball_x_r <= ball_x_l + BALL_SIZE - 1;
   ball_y_b <= ball_y_t + BALL_SIZE - 1;
   sq_ball_on <=
      '1' when (ball_x_l<=pix_x) and (pix_x<=ball_x_r) and
               (ball_y_t<=pix_y) and (pix_y<=ball_y_b) else
      '0';
   rom_addr <= pix_y(2 downto 0) - ball_y_t(2 downto 0);
   rom_col <= pix_x(2 downto 0) - ball_x_l(2 downto 0);
   rom_data <= BALL_ROM(to_integer(rom_addr));
   rom_bit <= rom_data(to_integer(not rom_col));
   rd_ball_on <=
      '1' when (sq_ball_on='1') and (rom_bit='1') else
      '0';
   ball_rgb <= "111100000000";
   ball_x_next <=
      to_unsigned((MAX_X)/2,10) when gra_still='1' else
      ball_x_reg + ball_vx_reg when ball_tick='1' else
      ball_x_reg ;
   ball_y_next <=
      to_unsigned((MAX_Y)/2,10) when gra_still='1' else
      ball_y_reg + ball_vy_reg when ball_tick='1' else
      ball_y_reg ;
   process(ball_vx_reg,ball_vy_reg,ball_x_l,ball_x_r,
           ball_y_t,ball_y_b,barl_y_t,barl_y_b,barr_y_t,barr_y_b,
           gra_still,serve_reg)
   begin
      miss_l_i <='0';
      miss_r_i <='0';
      ball_vx_next <= ball_vx_reg;
      ball_vy_next <= ball_vy_reg;
      if gra_still='1' then
         if serve_reg='0' then
            ball_vx_next <= BALL_V_N;
         else
            ball_vx_next <= BALL_V_P;
         end if;
         ball_vy_next <= BALL_V_P;
      elsif ball_y_t < 1 then
         ball_vy_next <= BALL_V_P;
      elsif ball_y_b > (MAX_Y-1) then
         ball_vy_next <= BALL_V_N;
      elsif (BARL_X_L<=ball_x_l) and (ball_x_l<=BARL_X_R) and
            (barl_y_t<=ball_y_b) and (ball_y_t<=barl_y_b) then
         ball_vx_next <= BALL_V_P;
      elsif (BARR_X_L<=ball_x_r) and (ball_x_r<=BARR_X_R) and
            (barr_y_t<=ball_y_b) and (ball_y_t<=barr_y_b) then
         ball_vx_next <= BALL_V_N;
      elsif ball_x_l < 2 or ball_x_l > MAX_X then
         miss_l_i <= '1';
      elsif ball_x_r > MAX_X then
         miss_r_i <= '1';
      end if;
   end process;
   serve_next <= '0' when miss_l_i='1' else
                 '1' when miss_r_i='1' else
                 serve_reg;
   miss_l <= miss_l_i;
   miss_r <= miss_r_i;
   process(barl_on,barr_on,rd_ball_on,barl_rgb,barr_rgb,ball_rgb)
   begin
      if barl_on='1' then
         rgb <= barl_rgb;
      elsif barr_on='1' then
         rgb <= barr_rgb;
      elsif rd_ball_on='1' then
         rgb <= ball_rgb;
      else
         rgb <= "111111110000";
      end if;
   end process;
   graph_on <= barl_on or barr_on or rd_ball_on;
end arch;
