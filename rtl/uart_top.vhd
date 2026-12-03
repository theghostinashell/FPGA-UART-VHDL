
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity uart_top is
    generic (
        CLK_FREQ  : positive := 100_000_000;
        BAUD_RATE : positive := 115_200
    );
    port (
        clk           : in  std_logic;
        rst           : in  std_logic;

        -- Transmitter interface
        tx_start      : in  std_logic;
        tx_data       : in  std_logic_vector(7 downto 0);
        tx_serial     : out std_logic;
        tx_busy       : out std_logic;

        -- Receiver interface
        rx_serial     : in  std_logic;
        rx_data       : out std_logic_vector(7 downto 0);
        rx_valid      : out std_logic;
        framing_error : out std_logic
    );
end entity uart_top;

architecture rtl of uart_top is

begin

    -- UART transmitter instance
    TX_INST : entity work.uart_tx
        generic map (
            CLK_FREQ  => CLK_FREQ,
            BAUD_RATE => BAUD_RATE
        )
        port map (
            clk       => clk,
            rst       => rst,
            tx_start  => tx_start,
            tx_data   => tx_data,
            tx_serial => tx_serial,
            tx_busy   => tx_busy
        );

    -- UART receiver instance
    RX_INST : entity work.uart_rx
        generic map (
            CLK_FREQ  => CLK_FREQ,
            BAUD_RATE => BAUD_RATE
        )
        port map (
            clk           => clk,
            rst           => rst,
            rx_serial     => rx_serial,
            rx_data       => rx_data,
            rx_valid      => rx_valid,
            framing_error => framing_error
        );

end architecture rtl;
