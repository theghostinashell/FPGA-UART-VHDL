
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.MATH_REAL.ALL;

entity uart_transceiver_tb is
end entity uart_transceiver_tb;

architecture behavior of uart_transceiver_tb is

    constant CLK_FREQ   : positive := 100_000_000;
    constant BAUD_RATE  : positive := 115_200;
    constant CLK_PERIOD : time := 10 ns;

    constant BIT_PERIOD : time :=
        (CLK_FREQ / BAUD_RATE) * CLK_PERIOD;

    signal clk           : std_logic := '0';
    signal rst           : std_logic := '1';

    signal tx_start      : std_logic := '0';
    signal tx_data       : std_logic_vector(7 downto 0)
                           := (others => '0');

    signal tx_serial     : std_logic;
    signal tx_busy       : std_logic;

    signal rx_serial     : std_logic;
    signal rx_data       : std_logic_vector(7 downto 0);
    signal rx_valid      : std_logic;
    signal framing_error : std_logic;

    -- Select between loopback and external stimulus
    signal loopback_en   : std_logic := '1';
    signal external_rx   : std_logic := '1';

    signal sim_done      : boolean := false;
    signal tests_passed  : natural := 0;

begin

    -- Instantiate complete UART transceiver
    DUT : entity work.uart_top
        generic map (
            CLK_FREQ  => CLK_FREQ,
            BAUD_RATE => BAUD_RATE
        )
        port map (
            clk           => clk,
            rst           => rst,
            tx_start      => tx_start,
            tx_data       => tx_data,
            tx_serial     => tx_serial,
            tx_busy       => tx_busy,
            rx_serial     => rx_serial,
            rx_data       => rx_data,
            rx_valid      => rx_valid,
            framing_error => framing_error
        );

    -- Generate system clock
    clk <= not clk after CLK_PERIOD / 2
           when not sim_done else '0';

    -- Receiver input selection
    rx_serial <= tx_serial when loopback_en = '1'
                 else external_rx;

    stimulus : process

        variable seed1 : positive := 123;
        variable seed2 : positive := 456;
        variable rand  : real;

        variable random_byte :
            std_logic_vector(7 downto 0);

        variable pass_count : natural := 0;

        procedure record_pass is
        begin
            pass_count := pass_count + 1;
            tests_passed <= pass_count;
        end procedure;

        -- Transmit a byte and verify received data
        procedure loopback_test(
            constant data : std_logic_vector(7 downto 0)
        ) is
        begin

            wait until falling_edge(clk);

            assert tx_busy = '0'
                report "Transmitter unexpectedly busy"
                severity failure;

            tx_data  <= data;
            tx_start <= '1';

            wait until rising_edge(clk);
            wait for 1 ns;
            tx_start <= '0';

            assert tx_busy = '1'
                report "Transmission failed to start"
                severity failure;

            -- Wait for receiver, with timeout
            wait until rx_valid = '1'
                for 12 * BIT_PERIOD;

            assert rx_valid = '1'
                report "Receiver timeout"
                severity failure;

            assert rx_data = data
                report "Loopback data mismatch"
                severity failure;

            assert framing_error = '0'
                report "Unexpected framing error"
                severity failure;

            -- Ensure transmitter finishes
            if tx_busy = '1' then
                wait until tx_busy = '0'
                    for 2 * BIT_PERIOD;
            end if;

            assert tx_busy = '0'
                report "Transmitter timeout"
                severity failure;

            wait for CLK_PERIOD;

            record_pass;

        end procedure;

    begin

        -- Initial reset
        rst <= '1';
        wait for 100 ns;

        wait until falling_edge(clk);
        rst <= '0';

        wait for 100 ns;

        ----------------------------------------
        -- TEST GROUP 1: Directed verification
        ----------------------------------------

        report "START: Directed tests" severity note;

        loopback_test(x"00");
        loopback_test(x"FF");
        loopback_test(x"55");
        loopback_test(x"AA");
        loopback_test(x"41");
        loopback_test(x"A5");

        report "PASS: All 6 directed tests"
            severity note;

        ----------------------------------------
        -- TEST GROUP 2: Exhaustive verification
        ----------------------------------------

        report "START: Exhaustive byte tests"
            severity note;

        for i in 0 to 255 loop

            loopback_test(
                std_logic_vector(to_unsigned(i, 8))
            );

        end loop;

        report "PASS: All 256 byte values"
            severity note;

        ----------------------------------------
        -- TEST GROUP 3: Pseudorandom verification
        ----------------------------------------

        report "START: Pseudorandom tests"
            severity note;

        for i in 1 to 100 loop

            uniform(seed1, seed2, rand);

            random_byte := std_logic_vector(
                to_unsigned(integer(floor(rand * 256.0)), 8)
            );

            loopback_test(random_byte);

        end loop;

        report "PASS: All 100 pseudorandom tests"
            severity note;

        ----------------------------------------
        -- TEST GROUP 4: Independent RX test
        ----------------------------------------

        loopback_en <= '0';
        external_rx <= '1';

        wait for 2 * BIT_PERIOD;
        wait for 3 ns;

        -- Start bit
        external_rx <= '0';
        wait for BIT_PERIOD;

        -- Independently transmit 0xA5, LSB first
        for i in 0 to 7 loop

            if i = 0 or i = 2 or i = 5 or i = 7 then
                external_rx <= '1';
            else
                external_rx <= '0';
            end if;

            wait for BIT_PERIOD;

        end loop;

        -- Valid stop bit
        external_rx <= '1';

        wait until rx_valid = '1'
            for 2 * BIT_PERIOD;

        assert rx_valid = '1' and rx_data = x"A5"
            report "Independent receiver test failed"
            severity failure;

        assert framing_error = '0'
            report "Unexpected receiver framing error"
            severity failure;

        record_pass;

        report "PASS: Independent receiver stimulus"
            severity note;

        wait for 2 * BIT_PERIOD;

        ----------------------------------------
        -- TEST GROUP 5: Invalid stop bit
        ----------------------------------------

        external_rx <= '0';
        wait for BIT_PERIOD;

        -- Eight zero-valued data bits
        wait for 8 * BIT_PERIOD;

        -- Keep line low instead of valid stop bit
        wait until framing_error = '1'
            for BIT_PERIOD;

        assert framing_error = '1'
            report "Framing error was not detected"
            severity failure;

        assert rx_valid = '0'
            report "Invalid frame accepted"
            severity failure;

        external_rx <= '1';

        record_pass;

        report "PASS: Framing error detection"
            severity note;

        wait for 2 * BIT_PERIOD;

        ----------------------------------------
        -- TEST GROUP 6: False start bit
        ----------------------------------------

        external_rx <= '0';
        wait for BIT_PERIOD / 4;

        external_rx <= '1';

        -- Monitor receiver throughout recovery
        for i in 1 to
            12 * (CLK_FREQ / BAUD_RATE) loop

            wait until falling_edge(clk);

            assert rx_valid = '0'
                report "False start produced valid data"
                severity failure;

            assert framing_error = '0'
                report "False start produced framing error"
                severity failure;

        end loop;

        record_pass;

        report "PASS: False start rejection"
            severity note;

        ----------------------------------------
        -- TEST GROUP 7: Reset recovery
        ----------------------------------------

        loopback_en <= '1';

        wait for 2 * BIT_PERIOD;

        wait until falling_edge(clk);

        tx_data  <= x"55";
        tx_start <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;
        tx_start <= '0';

        wait for 3 * BIT_PERIOD;

        -- Reset during active transmission
        wait until falling_edge(clk);
        rst <= '1';

        wait for 10 * CLK_PERIOD;

        assert tx_busy = '0'
            report "TX reset failed"
            severity failure;

        assert tx_serial = '1'
            report "TX line did not return to idle"
            severity failure;

        assert rx_valid = '0'
            report "RX reset failed"
            severity failure;

        assert framing_error = '0'
            report "Framing error not reset"
            severity failure;

        wait until falling_edge(clk);
        rst <= '0';

        wait for 2 * BIT_PERIOD;

        -- Verify communication works after reset
        loopback_test(x"5A");

        report "PASS: Reset and recovery"
            severity note;

        ----------------------------------------
        -- FINAL RESULTS
        ----------------------------------------

        report "TOTAL TESTS PASSED: "
               & integer'image(pass_count)
               severity note;

        report "ALL UART TRANSCEIVER TESTS PASSED"
            severity note;

        sim_done <= true;

        wait;

    end process;

end architecture behavior;
