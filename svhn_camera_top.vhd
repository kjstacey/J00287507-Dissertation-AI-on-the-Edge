library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library UNISIM;
use UNISIM.vcomponents.all;

entity ov7670_top is
    Port ( 
        clk100         : in    STD_LOGIC;

        OV7670_SIOC   : out   STD_LOGIC;
        OV7670_SIOD   : inout STD_LOGIC;
        OV7670_RESET  : out   STD_LOGIC;
        OV7670_PWDN   : out   STD_LOGIC;
        OV7670_VSYNC  : in    STD_LOGIC;
        OV7670_HREF   : in    STD_LOGIC;
        OV7670_PCLK   : in    STD_LOGIC;
        OV7670_XCLK   : out   STD_LOGIC;
        OV7670_D      : in    STD_LOGIC_VECTOR(7 downto 0);

        LED           : out   STD_LOGIC_VECTOR(7 downto 0);

        btn           : in    STD_LOGIC;
        btn_capture   : in    STD_LOGIC;
        sw_view_stored: in    STD_LOGIC;

        vga_red       : out   STD_LOGIC_VECTOR(3 downto 0);
        vga_green     : out   STD_LOGIC_VECTOR(3 downto 0);
        vga_blue      : out   STD_LOGIC_VECTOR(3 downto 0);
        vga_hsync     : out   STD_LOGIC;
        vga_vsync     : out   STD_LOGIC
    );
end ov7670_top;

architecture Behavioral of ov7670_top is
    signal clk50, clk25, buffered_pclk, resend, config_finished : std_logic;
    signal capture_addr, frame_addr : std_logic_vector(14 downto 0);
    signal capture_data, live_doutb, selected_pixel : std_logic_vector(11 downto 0);
    signal rgb565 : std_logic_vector(15 downto 0);
    signal capture_we : std_logic;
    signal capture_col : std_logic_vector(7 downto 0);
    signal capture_row : std_logic_vector(6 downto 0);
    signal vga_h_count, vga_v_count : std_logic_vector(9 downto 0);
    signal btn_cap_debounced : std_logic;
    signal btn_armed : std_logic := '1';
    signal request_toggle : std_logic := '0';
    signal req_sync, frozen_sync : std_logic_vector(2 downto 0) := (others => '0');
    attribute ASYNC_REG : string;
    attribute ASYNC_REG of req_sync, frozen_sync : signal is "TRUE";
    signal pending, frozen : std_logic := '0';
    signal sample_count : integer range 0 to 1024 := 0;
    signal pixel_index : integer range 0 to 1023 := 0;
    signal phase : integer range 0 to 3 := 0;
    signal pixel_hold : std_logic_vector(15 downto 0) := (others => '0');
    signal cnn_we : std_logic;
    signal cnn_addr : std_logic_vector(11 downto 0);
    signal cnn_data : std_logic_vector(7 downto 0);
    signal cnn_rst, cnn_start, cnn_done, cnn_feature_overflow, cnn_fc_overflow : std_logic;
    signal cnn_class : std_logic_vector(3 downto 0);
    signal cnn_score : std_logic_vector(31 downto 0);
    signal freeze_prev, result_valid : std_logic := '0';
    signal result_class : std_logic_vector(3 downto 0) := (others => '0');
    signal sw_sync : std_logic_vector(1 downto 0) := (others => '0');
    type thumb_type is array (0 to 1023) of std_logic_vector(11 downto 0);
    signal thumb : thumb_type;
    attribute ram_style : string;
    attribute ram_style of thumb : signal is "block";
    signal thumb_addr : integer range 0 to 1023 := 0;
    signal thumb_data : std_logic_vector(11 downto 0);
    signal thumb_box : std_logic := '0';
    COMPONENT clocking
        PORT (
            CLK_100 : IN  std_logic;
            CLK_50  : OUT std_logic;
            CLK_25  : OUT std_logic
        );
    END COMPONENT;

    COMPONENT debounce
        PORT (
            clk : IN  std_logic;
            i   : IN  std_logic;
            o   : OUT std_logic
        );
    END COMPONENT;

    COMPONENT ov7670_controller
        PORT (
            clk             : IN    std_logic;
            resend          : IN    std_logic;
            config_finished : OUT   std_logic;
            sioc            : OUT   std_logic;
            siod            : INOUT std_logic;
            reset           : OUT   std_logic;
            pwdn            : OUT   std_logic;
            xclk            : OUT   std_logic
        );
    END COMPONENT;

    COMPONENT ov7670_capture
        PORT (
            pclk    : IN  std_logic;
            vsync   : IN  std_logic;
            href    : IN  std_logic;
            d       : IN  std_logic_vector(7 downto 0);
            addr    : OUT std_logic_vector(14 downto 0);
            dout    : OUT std_logic_vector(11 downto 0);
            rgb565  : OUT std_logic_vector(15 downto 0);
            we      : OUT std_logic;
            col_out : OUT std_logic_vector(7 downto 0);
            row_out : OUT std_logic_vector(6 downto 0)
        );
    END COMPONENT;

    COMPONENT vga
        PORT (
            clk25       : IN  std_logic;
            vga_red     : OUT std_logic_vector(3 downto 0);
            vga_green   : OUT std_logic_vector(3 downto 0);
            vga_blue    : OUT std_logic_vector(3 downto 0);
            vga_hsync   : OUT std_logic;
            vga_vsync   : OUT std_logic;
            frame_addr  : OUT std_logic_vector(14 downto 0);
            frame_pixel : IN  std_logic_vector(11 downto 0);
            h_count_out : OUT std_logic_vector(9 downto 0);
            v_count_out : OUT std_logic_vector(9 downto 0)
        );
    END COMPONENT;

    COMPONENT blk_mem_gen_0
        PORT (
            clka  : IN  std_logic;
            clkb  : IN  std_logic;
            wea   : IN  std_logic_vector(0 downto 0);
            addra : IN  std_logic_vector(14 downto 0);
            addrb : IN  std_logic_vector(14 downto 0);
            dina  : IN  std_logic_vector(11 downto 0);
            doutb : OUT std_logic_vector(11 downto 0)
        );
    END COMPONENT;

    component svhn_complete_cnn_bram_top port (
        image_wr_clk : in std_logic; image_wr_en : in std_logic;
        image_wr_addr : in std_logic_vector(11 downto 0);
        image_wr_data : in std_logic_vector(7 downto 0);
        clk : in std_logic; rst : in std_logic; start : in std_logic;
        score_read_addr : in std_logic_vector(3 downto 0);
        score_read_data : out std_logic_vector(31 downto 0);
        predicted_class : out std_logic_vector(3 downto 0);
        predicted_score : out std_logic_vector(31 downto 0);
        feature_overflow_seen : out std_logic; fc_overflow_seen : out std_logic;
        conv1_finished : out std_logic; conv1_write_en : out std_logic;
        conv1_write_addr : out std_logic_vector(13 downto 0);
        conv1_write_data : out std_logic_vector(7 downto 0);
        pool1_finished : out std_logic; pool1_write_en : out std_logic;
        pool1_write_addr : out std_logic_vector(11 downto 0);
        pool1_write_data : out std_logic_vector(7 downto 0);
        conv2_finished : out std_logic; conv2_write_en : out std_logic;
        conv2_write_addr : out std_logic_vector(12 downto 0);
        conv2_write_data : out std_logic_vector(7 downto 0);
        pool2_finished : out std_logic; pool2_write_en : out std_logic;
        pool2_write_addr : out std_logic_vector(10 downto 0);
        pool2_write_data : out std_logic_vector(7 downto 0);
        conv3_finished : out std_logic; conv3_write_en : out std_logic;
        conv3_write_addr : out std_logic_vector(11 downto 0);
        conv3_write_data : out std_logic_vector(7 downto 0);
        spatial_finished : out std_logic; spatial_write_en : out std_logic;
        spatial_write_addr : out std_logic_vector(7 downto 0);
        spatial_write_data : out std_logic_vector(7 downto 0);
        fc_finished : out std_logic; fc_write_en : out std_logic;
        fc_write_addr : out std_logic_vector(3 downto 0);
        fc_write_data : out std_logic_vector(31 downto 0)
    ); end component;
begin
    Inst_clocking : clocking
        PORT MAP (
            CLK_100 => clk100,
            CLK_50  => clk50,
            CLK_25  => clk25
        );

    IBUFG_inst : IBUFG
        PORT MAP (
            I => OV7670_PCLK,
            O => buffered_pclk
        );

    --------------------------------------------------------------------
    -- Debounce
    --------------------------------------------------------------------
    res_deb : debounce
        PORT MAP (
            clk => clk50,
            i   => btn,
            o   => resend
        );

    cap_deb : debounce
        PORT MAP (
            clk => clk50,
            i   => btn_capture,
            o   => btn_cap_debounced
        );

    -- Freeze request toggles on each debounced press, as in EMNIST.
    process(clk50) begin
        if rising_edge(clk50) then
            if btn_cap_debounced = '0' then btn_armed <= '1';
            elsif btn_armed = '1' then
                request_toggle <= not request_toggle; btn_armed <= '0';
            end if;
        end if;
    end process;

    -- Centered 96x96 crop; sample the center of each 3x3 cell.
    -- A sample is accepted every >=6 PCLKs, allowing three byte writes.
    -- No freeze acknowledgement until the final blue byte has been written.
    cnn_we <= '1' when phase /= 0 else '0';
    cnn_addr <= std_logic_vector(to_unsigned(pixel_index*3+phase-1,12)) when phase /= 0 else (others => '0');
    with phase select cnn_data <=
        pixel_hold(15 downto 11) & pixel_hold(15 downto 13) when 1,
        pixel_hold(10 downto 5) & pixel_hold(10 downto 9) when 2,
        pixel_hold(4 downto 0) & pixel_hold(4 downto 2) when 3,
        x"00" when others;
    process(buffered_pclk)
        variable x,y,idx : integer;
    begin
        if rising_edge(buffered_pclk) then
            req_sync <= req_sync(1 downto 0) & request_toggle;
            if req_sync(2) /= req_sync(1) then
                if frozen = '1' then
                    frozen <= '0'; pending <= '0'; sample_count <= 0;
                else pending <= '1'; end if;
            end if;
            if OV7670_VSYNC = '1' and frozen = '0' then sample_count <= 0; end if;
            if phase /= 0 then
                if phase = 3 then
                    phase <= 0;
                    if pixel_index = 1023 and sample_count = 1024 and pending = '1' then
                        frozen <= '1'; pending <= '0';
                    end if;
                else phase <= phase+1; end if;
            elsif frozen = '0' and capture_we = '1' and OV7670_VSYNC = '0' then
                x := to_integer(unsigned(capture_col)); y := to_integer(unsigned(capture_row));
                if x >= 33 and x <= 126 and y >= 13 and y <= 106 then
                    if (x-33) mod 3 = 0 and (y-13) mod 3 = 0 then
                        idx := ((y-13)/3)*32+(x-33)/3;
                        if idx = sample_count then
                            pixel_index <= idx; pixel_hold <= rgb565; phase <= 1;
                            sample_count <= sample_count+1;
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;
    -- Separate inferred dual-clock RGB444 thumbnail RAM; old 8-bit IP unused.
    process(buffered_pclk) begin
        if rising_edge(buffered_pclk) then
            if phase = 1 then
                thumb(pixel_index) <= pixel_hold(15 downto 12) & pixel_hold(10 downto 7) & pixel_hold(4 downto 1);
            end if;
        end if;
    end process;
    -- Look ahead two pixels for synchronous thumbnail read and VGA register.
    process(clk25)
        variable x,y : integer;
    begin
        if rising_edge(clk25) then
            x := to_integer(unsigned(vga_h_count)); y := to_integer(unsigned(vga_v_count));
            if x >= 302 and x < 334 and y >= 200 and y < 232 then
                thumb_addr <= (y-200)*32+x-302;
            else thumb_addr <= 0; end if;
            thumb_data <= thumb(thumb_addr);
            frozen_sync <= frozen_sync(1 downto 0) & frozen;
            sw_sync <= sw_sync(0) & sw_view_stored;
            freeze_prev <= frozen_sync(2);
            if frozen_sync(2) = '0' then
                result_valid <= '0'; result_class <= (others => '0');
            elsif cnn_done = '1' then
                result_valid <= '1'; result_class <= cnn_class;
            end if;
        end if;
    end process;
    cnn_rst <= not frozen_sync(2);
    cnn_start <= frozen_sync(2) and not freeze_prev;
    thumb_box <= '1' when unsigned(vga_h_count) >= 304 and unsigned(vga_h_count) < 336
                   and unsigned(vga_v_count) >= 200 and unsigned(vga_v_count) < 232 else '0';
    selected_pixel <= thumb_data when sw_sync(1) = '1' and thumb_box = '1' else
                      x"222" when sw_sync(1) = '1' else live_doutb;
    fb_live : blk_mem_gen_0
        PORT MAP (
            clka  => buffered_pclk,
            wea(0)=> capture_we,
            addra => capture_addr,
            dina  => capture_data,

            clkb  => clk25,
            addrb => frame_addr,
            doutb => live_doutb
        );

    Inst_ov7670_controller : ov7670_controller
        PORT MAP (
            clk             => clk50,
            resend          => resend,
            config_finished => config_finished,
            sioc            => OV7670_SIOC,
            siod            => OV7670_SIOD,
            reset           => OV7670_RESET,
            pwdn            => OV7670_PWDN,
            xclk            => OV7670_XCLK
        );

    --------------------------------------------------------------------
    -- Camera capture
    --------------------------------------------------------------------
    Inst_ov7670_capture : ov7670_capture
        PORT MAP (
            pclk    => buffered_pclk,
            vsync   => OV7670_VSYNC,
            href    => OV7670_HREF,
            d       => OV7670_D,
            addr    => capture_addr,
            dout    => capture_data,
            rgb565  => rgb565,
            we      => capture_we,
            col_out => capture_col,
            row_out => capture_row
        );

    --------------------------------------------------------------------
    -- VGA
    --------------------------------------------------------------------
    Inst_vga : vga
        PORT MAP (
            clk25       => clk25,
            vga_red     => vga_red,
            vga_green   => vga_green,
            vga_blue    => vga_blue,
            vga_hsync   => vga_hsync,
            vga_vsync   => vga_vsync,
            frame_addr  => frame_addr,
            frame_pixel => selected_pixel,
            h_count_out => vga_h_count,
            v_count_out => vga_v_count
        );

    Inst_svhn_cnn : svhn_complete_cnn_bram_top port map (
        image_wr_clk => buffered_pclk,
        image_wr_en => cnn_we,
        image_wr_addr => cnn_addr,
        image_wr_data => cnn_data,
        clk => clk25,
        rst => cnn_rst,
        start => cnn_start,
        score_read_addr => (others => '0'),
        score_read_data => open,
        predicted_class => cnn_class,
        predicted_score => cnn_score,
        feature_overflow_seen => cnn_feature_overflow,
        fc_overflow_seen => cnn_fc_overflow,
        conv1_finished => open,
        conv1_write_en => open,
        conv1_write_addr => open,
        conv1_write_data => open,
        pool1_finished => open,
        pool1_write_en => open,
        pool1_write_addr => open,
        pool1_write_data => open,
        conv2_finished => open,
        conv2_write_en => open,
        conv2_write_addr => open,
        conv2_write_data => open,
        pool2_finished => open,
        pool2_write_en => open,
        pool2_write_addr => open,
        pool2_write_data => open,
        conv3_finished => open,
        conv3_write_en => open,
        conv3_write_addr => open,
        conv3_write_data => open,
        spatial_finished => open,
        spatial_write_en => open,
        spatial_write_addr => open,
        spatial_write_data => open,
        fc_finished => cnn_done,
        fc_write_en => open,
        fc_write_addr => open,
        fc_write_data => open
    );
    LED(3 downto 0) <= result_class;
    LED(5 downto 4) <= "00";
    LED(6) <= result_valid;
    LED(7) <= (cnn_feature_overflow or cnn_fc_overflow) when frozen_sync(2) = '1' else '0';
end Behavioral;
