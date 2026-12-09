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
        vga_vsync     : out   STD_LOGIC;

        -- Port B of the AXI-accessible, true dual-port BRAM mailbox.
        -- Addresses are BYTE offsets into the shared BRAM.
        mailbox_clkb  : out std_logic;
        mailbox_web   : out std_logic_vector(3 downto 0);
        mailbox_addrb : out std_logic_vector(31 downto 0);
        mailbox_dinb  : out std_logic_vector(31 downto 0);
        mailbox_doutb : in  std_logic_vector(31 downto 0)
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
    signal sw_sync : std_logic_vector(1 downto 0) := (others => '0');
    type thumb_type is array (0 to 1023) of std_logic_vector(11 downto 0);
    signal thumb : thumb_type;
    attribute ram_style : string;
    attribute ram_style of thumb : signal is "block";
    signal thumb_addr : integer range 0 to 1023 := 0;
    signal thumb_data : std_logic_vector(11 downto 0);
    signal thumb_box : std_logic := '0';
    signal test_rom_addr : std_logic_vector(18 downto 0);
    signal test_rom_data : std_logic_vector(7 downto 0);
    type mailbox_state_type is (
        MB_IDLE, MB_SET_ADDR, MB_WAIT_ROM, MB_CAPTURE,
        MB_WRITE_WORD, MB_WRITE_IMAGE_INDEX, MB_WRITE_EXPECTED,
        MB_WRITE_STATUS, MB_STATUS_HOLD,
        MB_STATUS_ADDR, MB_STATUS_WAIT, MB_STATUS_CHECK,
        MB_RESULT_ADDR, MB_RESULT_WAIT, MB_RESULT_CAPTURE,
        MB_CLEAR_STATUS, MB_NEXT_IMAGE, MB_TEST_DONE
    );
    signal mailbox_state : mailbox_state_type := MB_IDLE;
    signal image_index : integer range 0 to SVHN_TEST_COUNT - 1 := 0;
    signal image_byte_index : integer range 0 to SVHN_BYTES_PER_IMAGE - 1 := 0;
    signal word_index  : integer range 0 to 767 := 0;
    signal byte_index  : integer range 0 to 3 := 0;
    signal word_buffer : std_logic_vector(31 downto 0) := (others => '0');

    signal mailbox_we_reg   : std_logic_vector(3 downto 0) := (others => '0');
    signal mailbox_addr_reg : std_logic_vector(31 downto 0) := (others => '0');
    signal mailbox_din_reg  : std_logic_vector(31 downto 0) := (others => '0');

    signal predicted_class  : std_logic_vector(3 downto 0) := (others => '0');
    signal correct_count    : integer range 0 to SVHN_TEST_COUNT := 0;
    signal test_done_flag   : std_logic := '0';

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


begin
    mailbox_clkb <= clk25;
    mailbox_web <= mailbox_we_reg;
    mailbox_addrb <= mailbox_addr_reg;
    mailbox_dinb <= mailbox_din_reg;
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

    test_rom_addr <= std_logic_vector(to_unsigned(
        image_index * SVHN_BYTES_PER_IMAGE + image_byte_index, 19));

    test_image_rom : blk_mem_gen_1
        PORT MAP (
            clka => clk25,
            addra => test_rom_addr,
            douta => test_rom_data
        );

    --------------------------------------------------------------------
    -- SVHN ROM -> shared mailbox -> ARM/Cloud Run -> mailbox result.
    -- Uses the existing SVHN SDK mailbox byte offsets.
    -- One synchronous ROM read and synchronous BRAM read are assumed.
    --------------------------------------------------------------------
    process(clk25)
    begin
        if rising_edge(clk25) then
            mailbox_we_reg <= "0000";

            case mailbox_state is
                when MB_IDLE =>
                    if sw_sync(1) = '1' then
                        image_index <= 0;
                        image_byte_index <= 0;
                        word_index <= 0;
                        byte_index <= 0;
                        correct_count <= 0;
                        test_done_flag <= '0';
                        word_buffer <= (others => '0');
                        mailbox_state <= MB_SET_ADDR;
                    end if;

                when MB_SET_ADDR =>
                    mailbox_state <= MB_WAIT_ROM;

                when MB_WAIT_ROM =>
                    mailbox_state <= MB_CAPTURE;

                when MB_CAPTURE =>
                    case byte_index is
                        when 0 => word_buffer(7 downto 0) <= test_rom_data;
                        when 1 => word_buffer(15 downto 8) <= test_rom_data;
                        when 2 => word_buffer(23 downto 16) <= test_rom_data;
                        when 3 => word_buffer(31 downto 24) <= test_rom_data;
                        when others => null;
                    end case;
                    if byte_index = 3 then
                        mailbox_state <= MB_WRITE_WORD;
                    else
                        image_byte_index <= image_byte_index + 1;
                        byte_index <= byte_index + 1;
                        mailbox_state <= MB_SET_ADDR;
                    end if;

                when MB_WRITE_WORD =>
                    mailbox_we_reg <= "1111";
                    mailbox_addr_reg <= std_logic_vector(to_unsigned(word_index * 4, 32));
                    mailbox_din_reg <= word_buffer;
                    if image_byte_index = SVHN_BYTES_PER_IMAGE - 1 then
                        mailbox_state <= MB_WRITE_IMAGE_INDEX;
                    else
                        image_byte_index <= image_byte_index + 1;
                        word_index <= word_index + 1;
                        byte_index <= 0;
                        word_buffer <= (others => '0');
                        mailbox_state <= MB_SET_ADDR;
                    end if;

                when MB_WRITE_IMAGE_INDEX =>
                  
                    mailbox_we_reg <= "1111";
                    mailbox_addr_reg <= x"00000C04";
                    -- Index 0..99 within each repeating pass.
                    mailbox_din_reg <= std_logic_vector(to_unsigned(image_index, 32));
                    mailbox_state <= MB_WRITE_EXPECTED;

                when MB_WRITE_EXPECTED =>
                    
                    mailbox_we_reg <= "1111";
                    mailbox_addr_reg <= x"00000C0C";
                    mailbox_din_reg <= std_logic_vector(resize(
                        unsigned(SVHN_LABEL_ROM(image_index)), 32));
                    mailbox_state <= MB_WRITE_STATUS;

                when MB_WRITE_STATUS =>
                   
                    mailbox_we_reg <= "1111";
                    mailbox_addr_reg <= x"00000C00";
                    mailbox_din_reg <= x"00000001";
                    mailbox_state <= MB_STATUS_HOLD;

                when MB_STATUS_HOLD =>
                    
                    mailbox_we_reg <= "1111";
                    mailbox_addr_reg <= x"00000C00";
                    mailbox_din_reg <= x"00000001";
                    mailbox_state <= MB_STATUS_ADDR;

                when MB_STATUS_ADDR =>
                   
                    mailbox_we_reg <= "0000";
                    mailbox_addr_reg <= x"00000C00";
                    mailbox_state <= MB_STATUS_WAIT;

                when MB_STATUS_WAIT =>
                  
                    mailbox_we_reg <= "0000";
                    mailbox_addr_reg <= x"00000C00";
                    mailbox_state <= MB_STATUS_CHECK;

                when MB_STATUS_CHECK =>
                    if mailbox_doutb = x"00000002" then
                        mailbox_state <= MB_RESULT_ADDR;
                    else
                        mailbox_state <= MB_STATUS_ADDR;
                    end if;

                when MB_RESULT_ADDR =>
                    
                    mailbox_we_reg <= "0000";
                    mailbox_addr_reg <= x"00000C08";
                    mailbox_state <= MB_RESULT_WAIT;

                when MB_RESULT_WAIT =>
                    
                    mailbox_we_reg <= "0000";
                    mailbox_addr_reg <= x"00000C08";
                    mailbox_state <= MB_RESULT_CAPTURE;

                when MB_RESULT_CAPTURE =>
                    predicted_class <= mailbox_doutb(3 downto 0);
                    if mailbox_doutb = std_logic_vector(resize(unsigned(SVHN_LABEL_ROM(image_index)), 32)) then
                        correct_count <= correct_count + 1;
                    end if;
                    mailbox_state <= MB_CLEAR_STATUS;

                when MB_CLEAR_STATUS =>
                 
                    mailbox_we_reg <= "1111";
                    mailbox_addr_reg <= x"00000C00";
                    mailbox_din_reg <= x"00000000";
                    mailbox_state <= MB_NEXT_IMAGE;

                when MB_NEXT_IMAGE =>
                    if image_index = SVHN_TEST_COUNT - 1 then
                        -- Toggle LED7 after each complete pass (USB-free heartbeat).
                        test_done_flag <= not test_done_flag;
                        -- Restart the ROM and reset the per-pass correct count.
                        image_index <= 0;
                        correct_count <= 0;
                    else
                        image_index <= image_index + 1;
                    end if;
                    image_byte_index <= 0;
                    word_index <= 0;
                    byte_index <= 0;
                    word_buffer <= (others => '0');
                    mailbox_state <= MB_SET_ADDR;

                when MB_TEST_DONE =>
                    -- Unreachable during continuous power testing.
                    mailbox_state <= MB_IDLE;
            end case;
        end if;
    end process;

    -- LED[6:0] displays the correct count within the current pass.
    -- LED7 toggles on each completed pass (visible heartbeat without USB).
    LED(6 downto 0) <= std_logic_vector(to_unsigned(correct_count, 7));
    LED(7) <= test_done_flag;

end Behavioral;
