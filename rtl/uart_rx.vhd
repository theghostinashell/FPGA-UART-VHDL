
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity uart_rx is
    generic (
        CLK_FREQ  : positive := 100_000_000;
        BAUD_RATE : positive := 115_200
    );
    port (
        clk           : in  std_logic;
        rst           : in  std_logic;
        rx_serial     : in  std_logic;
        rx_data       : out std_logic_vector(7 downto 0);
        rx_valid      : out std_logic;
        framing_error : out std_logic
    );
end entity uart_rx;

architecture rtl of uart_rx is

    constant CLKS_PER_BIT : positive :=
        CLK_FREQ / BAUD_RATE;

    constant HALF_BIT : positive :=
        CLKS_PER_BIT / 2;

    type state_type is (
        IDLE,
        START_BIT,
        DATA_BITS,
        STOP_BIT
    );

    signal state : state_type := IDLE;

    signal clk_count : integer range
        0 to CLKS_PER_BIT - 1 := 0;

    signal bit_index : integer range
        0 to 7 := 0;

    signal data_reg : std_logic_vector(7 downto 0)
        := (others => '0');

    -- Asynchronous input synchronizer
    signal rx_meta : std_logic := '1';
    signal rx_sync : std_logic := '1';

    attribute ASYNC_REG : string;
    attribute ASYNC_REG of rx_meta : signal is "TRUE";
    attribute ASYNC_REG of rx_sync : signal is "TRUE";

begin

    -- Two-stage input synchronization
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                rx_meta <= '1';
                rx_sync <= '1';
            else
                rx_meta <= rx_serial;
                rx_sync <= rx_meta;
            end if;
        end if;
    end process;

    -- UART receiver state machine
    process(clk)
    begin
        if rising_edge(clk) then

            if rst = '1' then
                state         <= IDLE;
                clk_count     <= 0;
                bit_index     <= 0;
                data_reg      <= (others => '0');
                rx_data       <= (others => '0');
                rx_valid      <= '0';
                framing_error <= '0';

            else

                -- Default: one-clock output pulses
                rx_valid      <= '0';
                framing_error <= '0';

                case state is

                    when IDLE =>
                        clk_count <= 0;
                        bit_index <= 0;

                        if rx_sync = '0' then
                            state <= START_BIT;
                        end if;

                    when START_BIT =>
                        if clk_count = HALF_BIT - 1 then
                            clk_count <= 0;

                            -- Confirm a valid start bit
                            if rx_sync = '0' then
                                state <= DATA_BITS;
                            else
                                state <= IDLE;
                            end if;

                        else
                            clk_count <= clk_count + 1;
                        end if;

                    when DATA_BITS =>
                        if clk_count = CLKS_PER_BIT - 1 then
                            clk_count <= 0;

                            -- Reconstruct the received byte
                            data_reg(bit_index) <= rx_sync;

                            if bit_index = 7 then
                                bit_index <= 0;
                                state <= STOP_BIT;
                            else
                                bit_index <= bit_index + 1;
                            end if;

                        else
                            clk_count <= clk_count + 1;
                        end if;

                    when STOP_BIT =>
                        if clk_count = CLKS_PER_BIT - 1 then
                            clk_count <= 0;

                            if rx_sync = '1' then
                                rx_data  <= data_reg;
                                rx_valid <= '1';
                            else
                                framing_error <= '1';
                            end if;

                            state <= IDLE;

                        else
                            clk_count <= clk_count + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;

end architecture rtl;
