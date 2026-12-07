library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ov7670_capture is
    Port (
        pclk  : in   STD_LOGIC;
        vsync : in   STD_LOGIC;
        href  : in   STD_LOGIC;
        d     : in   STD_LOGIC_VECTOR (7 downto 0);
        addr  : out  STD_LOGIC_VECTOR (14 downto 0);
        dout  : out  STD_LOGIC_VECTOR (11 downto 0);
        rgb565 : out std_logic_vector(15 downto 0);
        we    : out  STD_LOGIC;
        col_out : OUT std_logic_vector(7 downto 0); -- ADDED
        row_out : OUT std_logic_vector(6 downto 0)  -- ADDED
    );
end ov7670_capture;

architecture Behavioral of ov7670_capture is
    signal col : integer range 0 to 160 := 0;
    signal row : integer range 0 to 120 := 0;
    signal phase, href_prev : std_logic := '0';
    signal high_byte : std_logic_vector(7 downto 0) := (others => '0');
begin
    process(pclk)
        variable pixel : std_logic_vector(15 downto 0);
    begin
        if rising_edge(pclk) then
            we <= '0';
            href_prev <= href;
            if vsync = '1' then
                col <= 0; row <= 0; phase <= '0'; href_prev <= '0';
            elsif href = '1' then
                if phase = '0' then
                    high_byte <= d; phase <= '1';
                else
                    phase <= '0';
                    if col < 160 and row < 120 then
                        pixel := high_byte & d;
                        rgb565 <= pixel;
                        dout <= pixel(15 downto 12) & pixel(10 downto 7) & pixel(4 downto 1);
                        addr <= std_logic_vector(to_unsigned(row*160+col,15));
                        col_out <= std_logic_vector(to_unsigned(col,8));
                        row_out <= std_logic_vector(to_unsigned(row,7));
                        we <= '1'; col <= col+1;
                    end if;
                end if;
            else
                phase <= '0';
                if href_prev = '1' then
                    col <= 0;
                    if row < 120 then row <= row+1; end if;
                end if;
            end if;
        end if;
    end process;
end Behavioral;
