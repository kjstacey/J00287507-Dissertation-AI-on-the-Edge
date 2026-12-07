library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

use work.svhn_test_rom_pkg.all;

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
    signal cnn_done, cnn_feature_overflow, cnn_fc_overflow : std_logic;
    signal cnn_class : std_logic_vector(3 downto 0);
    signal cnn_score : std_logic_vector(31 downto 0);
    signal sw_sync : std_logic_vector(1 downto 0) := (others => '0');
    type thumb_type is array (0 to 1023) of std_logic_vector(11 downto 0);
    signal thumb : thumb_type;
    attribute ram_style : string;
    attribute ram_style of thumb : signal is "block";
    signal thumb_addr : integer range 0 to 1023 := 0;
    signal thumb_data : std_logic_vector(11 downto 0);
    signal thumb_box : std_logic := '0';
    -- Controlled benchmark: same ROM-fed architecture as EMNIST.
    type test_state_type is (TEST_IDLE, TEST_ADDRESS, TEST_ROM_WAIT,
        TEST_WRITE, TEST_ADVANCE, TEST_RESET_1, TEST_RESET_2,
        TEST_START, TEST_WAIT_DONE, TEST_NEXT, TEST_FINISHED, TEST_FAULT);
    signal test_state : test_state_type := TEST_IDLE;
    signal test_index : integer range 0 to SVHN_TEST_COUNT-1 := 0;
    signal test_pixel : integer range 0 to SVHN_BYTES_PER_IMAGE-1 := 0;
    signal correct_count, agreement_count : integer range 0 to SVHN_TEST_COUNT := 0;
    signal test_complete_flag : std_logic := '0';
    signal test_rom_addr : std_logic_vector(18 downto 0);
    signal test_rom_data : std_logic_vector(7 downto 0);
    signal test_wr_en : std_logic := '0';
    signal test_wr_addr : std_logic_vector(11 downto 0) := (others => '0');
    signal test_wr_data : std_logic_vector(7 downto 0) := (others => '0');
    signal test_cnn_rst : std_logic := '1';
    signal test_cnn_start : std_logic := '0';
    signal watchdog : integer range 0 to 10000000 := 0;
    signal count_select_sync : std_logic_vector(1 downto 0) := (others => '0');
    attribute ASYNC_REG of count_select_sync : signal is "TRUE";
    -- Speed counters: same measurement boundaries as EMNIST speed top.
    signal image_cycle_counter, cnn_cycle_counter, batch_cycle_counter : unsigned(31 downto 0) := (others => '0');
    signal last_image_cycles, last_cnn_cycles, total_batch_cycles : std_logic_vector(31 downto 0) := (others => '0');
    signal saved_correct, saved_agreement : integer range 0 to SVHN_TEST_COUNT := 0;
    signal processed_count : integer range 0 to SVHN_TEST_COUNT := 0;
    signal batch_done_pulse : std_logic := '0';
    signal dbg_test_index, dbg_correct_count, dbg_processed_count, dbg_agreement_count : std_logic_vector(6 downto 0);
    signal dbg_running, dbg_fault : std_logic;
    attribute mark_debug : string;
    attribute mark_debug of last_image_cycles, last_cnn_cycles, total_batch_cycles,
        batch_done_pulse, dbg_test_index, dbg_correct_count,
        dbg_processed_count, dbg_agreement_count, dbg_running, dbg_fault,
        test_complete_flag, cnn_done : signal is "true";
    component blk_mem_gen_1 port (
        clka : in std_logic;
        addra : in std_logic_vector(18 downto 0);
        douta : out std_logic_vector(7 downto 0)
    ); end component;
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
    -- Preserve the original three-phase camera sample timing.
    -- Retain the camera ROI and thumbnail sampling schedule.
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
            count_select_sync <= count_select_sync(0) & btn_cap_debounced;
        end if;
    end process;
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

    dbg_test_index <= std_logic_vector(to_unsigned(test_index, 7));
    dbg_correct_count <= std_logic_vector(to_unsigned(saved_correct, 7));
    dbg_agreement_count <= std_logic_vector(to_unsigned(saved_agreement, 7));
    dbg_processed_count <= std_logic_vector(to_unsigned(processed_count, 7));
    dbg_running <= '0' when test_state = TEST_IDLE or test_state = TEST_FINISHED or test_state = TEST_FAULT else '1';
    dbg_fault <= '1' when test_state = TEST_FAULT else '0';

    test_rom_addr <= std_logic_vector(to_unsigned(
        test_index * SVHN_BYTES_PER_IMAGE + test_pixel, 19));

    test_image_rom : blk_mem_gen_1
        PORT MAP (
            clka => clk25,
            addra => test_rom_addr,
            douta => test_rom_data
        );

    --------------------------------------------------------------------
    -- Load each image into the CNN's *writable* image RAM, reset the CNN
    -- control logic, issue a one-cycle start pulse, and score FC10 output.
    -- One ROM output pipeline stage is assumed (no optional output reg).
    --------------------------------------------------------------------
    process(clk25)
    begin
        if rising_edge(clk25) then
            test_wr_en <= '0';
            test_cnn_start <= '0';
            batch_done_pulse <= '0';

            -- Count identical intervals to the EMNIST speed implementation.
            -- Batch snapshots exclude TEST_NEXT after the last result.
            if test_state = TEST_IDLE or test_state = TEST_FINISHED then
                image_cycle_counter <= (others => '0');
                cnn_cycle_counter <= (others => '0');
                batch_cycle_counter <= (others => '0');
            elsif test_state /= TEST_FAULT then
                batch_cycle_counter <= batch_cycle_counter + 1;
                if test_state = TEST_ADDRESS and test_pixel = 0 then
                    image_cycle_counter <= to_unsigned(1, 32);
                elsif test_state /= TEST_NEXT then
                    image_cycle_counter <= image_cycle_counter + 1;
                end if;
                if test_state = TEST_START then
                    cnn_cycle_counter <= to_unsigned(1, 32);
                elsif test_state = TEST_WAIT_DONE then
                    cnn_cycle_counter <= cnn_cycle_counter + 1;
                end if;
            end if;

            case test_state is
                when TEST_IDLE =>
                    test_cnn_rst <= '1';
                    if sw_sync(1) = '1' then
                        correct_count <= 0;
                        agreement_count <= 0;
                        processed_count <= 0;
                        test_index <= 0;
                        test_pixel <= 0;
                        test_complete_flag <= '0';
                        test_state <= TEST_ADDRESS;
                    end if;

                when TEST_ADDRESS =>
                    test_state <= TEST_ROM_WAIT;

                when TEST_ROM_WAIT =>
                    -- ROM data is registered at the clock edge; use it in
                    -- the following state.
                    test_state <= TEST_WRITE;

                when TEST_WRITE =>
                    test_wr_addr <= std_logic_vector(to_unsigned(test_pixel, 12));
                    test_wr_data <= test_rom_data;
                    test_wr_en <= '1';
                    test_state <= TEST_ADVANCE;

                when TEST_ADVANCE =>
                    -- The CNN RAM consumes the prior cycle's write enable.
                    if test_pixel = SVHN_BYTES_PER_IMAGE - 1 then
                        test_state <= TEST_RESET_1;
                    else
                        test_pixel <= test_pixel + 1;
                        test_state <= TEST_ADDRESS;
                    end if;

                when TEST_RESET_1 =>
                    test_cnn_rst <= '1';
                    test_state <= TEST_RESET_2;

                when TEST_RESET_2 =>
                    test_cnn_rst <= '1';
                    test_state <= TEST_START;

                when TEST_START =>
                    test_cnn_rst <= '0';
                    test_cnn_start <= '1';
                    watchdog <= 0;
                    test_state <= TEST_WAIT_DONE;

                when TEST_WAIT_DONE =>
                    if cnn_feature_overflow = '1' or cnn_fc_overflow = '1' or watchdog = 10000000 then
                        test_state <= TEST_FAULT;
                    elsif cnn_done = '1' then
                        if unsigned(cnn_class) > 9 then
                            test_state <= TEST_FAULT;
                        else
                        last_image_cycles <= std_logic_vector(image_cycle_counter + 1);
                        last_cnn_cycles <= std_logic_vector(cnn_cycle_counter + 1);
                        processed_count <= processed_count + 1;
                        if test_index = SVHN_TEST_COUNT - 1 then
                            total_batch_cycles <= std_logic_vector(batch_cycle_counter + 1);
                        end if;
                        if cnn_class = SVHN_INTEGER_ROM(test_index) then
                            agreement_count <= agreement_count + 1;
                        end if;
                        if cnn_class = SVHN_LABEL_ROM(test_index) then
                            correct_count <= correct_count + 1;
                        end if;
                        test_state <= TEST_NEXT;
                        end if;
                    else
                        watchdog <= watchdog + 1;
                    end if;

                when TEST_NEXT =>
                    test_cnn_rst <= '1';
                    if test_index = SVHN_TEST_COUNT - 1 then
                        -- Counters already include the final prediction.
                        saved_correct <= correct_count;
                        saved_agreement <= agreement_count;
                        batch_done_pulse <= '1';
                        test_complete_flag <= '1';
                        test_state <= TEST_FINISHED;
                    else
                        test_index <= test_index + 1;
                        test_pixel <= 0;
                        test_state <= TEST_ADDRESS;
                    end if;

                when TEST_FINISHED =>
                    -- One batch per switch activation, as in EMNIST speed.
                    -- Hold final timing and accuracy snapshots for ILA.
                    if sw_sync(1) = '0' then
                        test_complete_flag <= '0';
                        test_state <= TEST_IDLE;
                    end if;
                when TEST_FAULT =>
                    test_cnn_rst <= '1';
                    if sw_sync(1) = '0' then
                        test_state <= TEST_IDLE;
                    end if;
            end case;
        end if;
    end process;

    Inst_svhn_cnn : svhn_complete_cnn_bram_top port map (
        image_wr_clk => clk25,
        image_wr_en => test_wr_en,
        image_wr_addr => test_wr_addr,
        image_wr_data => test_wr_data,
        clk => clk25,
        rst => test_cnn_rst,
        start => test_cnn_start,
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
    -- Same accuracy display as EMNIST. Hold capture button after completion
    -- to read integer agreement instead; release to read dataset accuracy.
    LED(6 downto 0) <= "1111111" when test_state = TEST_FAULT else
        std_logic_vector(to_unsigned(saved_agreement,7)) when count_select_sync(1) = '1' and test_complete_flag = '1' else
        std_logic_vector(to_unsigned(saved_correct,7)) when test_complete_flag = '1' else
        std_logic_vector(to_unsigned(correct_count,7));
    LED(7) <= test_complete_flag when test_state /= TEST_FAULT else '0';
end Behavioral;
