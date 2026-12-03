
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity uart_tb is
end entity uart_tb;

architecture behavior of uart_tb is

    constant CLK_FREQ   : positive := 100_000_000;
    constant BAUD_RATE  : positive := 115_200;

    constant CLK_PERIOD : time := 10 ns;

    constant BIT_PERIOD : time :=
        (CLK_FREQ / BAUD_RATE) * CLK_PERIOD;

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '1';
    signal tx_start  : std_logic := '0';
    signal tx_data   : std_logic_vector(7 downto 0)
                     := (others => '0');

    signal tx_serial : std_logic;
    signal tx_busy   : std_logic;

    signal sim_done  : boolean := false;

begin

    -- Instantiate the device under test
    DUT : entity work.uart_tx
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

    -- Generate a 100 MHz system clock
    clk <= not clk after CLK_PERIOD / 2
           when not sim_done else '0';

    -- Generate stimulus and verify outputs
    stimulus : process

        procedure send_and_check(
            constant data : std_logic_vector(7 downto 0)
        ) is
        begin

            -- Wait until transmitter is ready
            wait until falling_edge(clk);

            assert tx_busy = '0'
                report "Transmitter not ready"
                severity failure;

            -- Request a transmission
            tx_data  <= data;
            tx_start <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;

            tx_start <= '0';

            assert tx_busy = '1'
                report "Busy signal failed"
                severity failure;

            -- Sample the middle of the start bit
            wait for BIT_PERIOD / 2 - 1 ns;

            assert tx_serial = '0'
                report "Invalid start bit"
                severity failure;

            -- Check all eight data bits, LSB first
            for i in 0 to 7 loop

                wait for BIT_PERIOD;

                assert tx_serial = data(i)
                    report "Data bit mismatch at index "
                           & integer'image(i)
                    severity failure;

                assert tx_busy = '1'
                    report "Busy dropped during transmission"
                    severity failure;

            end loop;

            -- Check the stop bit
            wait for BIT_PERIOD;

            assert tx_serial = '1'
                report "Invalid stop bit"
                severity failure;

            assert tx_busy = '1'
                report "Busy dropped during stop bit"
                severity failure;

            -- Verify the transmission has finished
            wait for BIT_PERIOD / 2 + 1 ns;

            assert tx_busy = '0'
                report "Busy did not return to idle"
                severity failure;

            assert tx_serial = '1'
                report "Serial line not idle"
                severity failure;

            report "PASS: Transmitted decimal value "
                   & integer'image(to_integer(unsigned(data)))
                severity note;

        end procedure;

    begin

        -- Apply synchronous reset
        rst <= '1';
        wait for 100 ns;

        wait until falling_edge(clk);
        rst <= '0';

        wait for 100 ns;

        -- Directed verification tests
        send_and_check(x"00");
        send_and_check(x"FF");
        send_and_check(x"55");
        send_and_check(x"AA");
        send_and_check(x"41");
        send_and_check(x"A5");

        report "ALL UART TRANSMITTER TESTS PASSED"
            severity note;

        sim_done <= true;

        wait;

    end process;

end architecture behavior;
