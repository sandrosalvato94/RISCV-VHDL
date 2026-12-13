--------------------------------------------------------------------------------
-- tb_rst_sync: self-checking testbench for rst_sync of base_lib.
--
-- For every release instant within the clock period (but not on the edge) and for
-- 2 and 3 stages: the output goes low without a clock edge, stays low until the
-- STAGES-th rising edge after the release, then stays high.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

library base_lib;

entity tb_rst_sync is
end entity tb_rst_sync;

architecture sim of tb_rst_sync is

  constant PERIOD : time := 10 ns;

  signal clk   : std_logic := '0';
  signal rst_n : std_logic := '1';
  signal rst_s : std_logic_vector(2 to 3); -- output, by number of stages

begin

  clk <= not clk after PERIOD / 2;

  gen_stages : for s in 2 to 3 generate
    u_dut : entity base_lib.rst_sync
      generic map (STAGES => s)
      port map (clk_i => clk, rst_ni => rst_n, rst_no => rst_s(s));
  end generate gen_stages;

  stim : process
    variable expected : std_logic;
    variable checks   : natural := 0;

    procedure check(s : positive; e : std_logic; what : string) is
    begin
      assert rst_s(s) = e
        report "FAIL " & what & " STAGES=" & integer'image(s) & ": rst_no=" &
               std_logic'image(rst_s(s)) & " (expected " & std_logic'image(e) & ")"
        severity error;
      checks := checks + 1;
    end procedure;
  begin
    for phase in 1 to 9 loop
      wait until rising_edge(clk);
      wait for phase * 1 ns;
      rst_n <= '0';
      wait for 100 ps; -- no rising edge in between
      check(2, '0', "asynchronous assertion");
      check(3, '0', "asynchronous assertion");

      wait until rising_edge(clk);
      wait until rising_edge(clk);
      wait for phase * 1 ns;
      rst_n <= '1';
      wait for 100 ps;
      check(2, '0', "release before the clock edge");
      check(3, '0', "release before the clock edge");

      for edge in 1 to 5 loop
        wait until rising_edge(clk);
        wait for 100 ps;
        for s in 2 to 3 loop
          expected := '1' when edge >= s else '0';
          check(s, expected, "edge " & integer'image(edge) & " after release");
        end loop;
      end loop;
    end loop;

    report "tb_rst_sync: PASS (" & integer'image(checks) & " checks)" severity note;
    std.env.finish;
  end process stim;

end architecture sim;
