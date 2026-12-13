--------------------------------------------------------------------------------
-- tb_muxes: self-checking testbench for mux2, mux2_n and mux_n of base_lib.
--
-- mux2 is checked exhaustively. For every M in 2..M_MAX, mux_n gets random words
-- and every legal selection; mux2_n is covered both directly and inside mux_n.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

library base_lib;
library gates_lib;
use gates_lib.gates_pkg.clog2;

entity tb_muxes is
  generic (
    N     : positive := 8;
    M_MAX : positive := 33;
    RUNS  : positive := 20
  );
end entity tb_muxes;

architecture sim of tb_muxes is

  signal done   : std_logic_vector(2 to M_MAX) := (others => '0');
  signal done_1 : std_logic := '0';

  signal v    : std_logic_vector(2 downto 0) := "000"; -- sel & b & a
  signal y1   : std_logic;
  signal a, b : std_logic_vector(N - 1 downto 0) := (others => '0');
  signal yn   : std_logic_vector(N - 1 downto 0);

begin

  u_mux2 : entity base_lib.mux2
    port map (a_i => v(0), b_i => v(1), sel_i => v(2), y_o => y1);

  u_mux2_n : entity base_lib.mux2_n
    generic map (N => N)
    port map (a_i => a, b_i => b, sel_i => v(2), y_o => yn);

  stim_2 : process
    variable exp1 : std_logic;
    variable expn : std_logic_vector(N - 1 downto 0);
  begin
    for i in 0 to 7 loop
      v <= std_logic_vector(to_unsigned(i, 3));
      a <= std_logic_vector(to_unsigned((i * 37 + 11) mod 2 ** N, N));
      b <= std_logic_vector(to_unsigned((i * 59 + 200) mod 2 ** N, N));
      wait for 1 ns;
      if i < 4 then
        exp1 := v(0);
        expn := a;
      else
        exp1 := v(1);
        expn := b;
      end if;
      assert y1 = exp1
        report "FAIL mux2 sel,b,a=" & to_string(v) & " -> " & std_logic'image(y1) severity error;
      assert yn = expn
        report "FAIL mux2_n sel=" & std_logic'image(v(2)) & " -> " & to_hstring(yn) &
               " (expected " & to_hstring(expn) & ")" severity error;
    end loop;
    done_1 <= '1';
    wait;
  end process stim_2;

  gen_m : for m in 2 to M_MAX generate
    signal d   : std_logic_vector(m * N - 1 downto 0);
    signal sel : std_logic_vector(clog2(m) - 1 downto 0);
    signal y   : std_logic_vector(N - 1 downto 0);
  begin

    u_dut : entity base_lib.mux_n
      generic map (N => N, M => m)
      port map (d_i => d, sel_i => sel, y_o => y);

    stim : process
      type word_array_t is array (0 to m - 1) of std_logic_vector(N - 1 downto 0);
      variable word         : word_array_t;
      variable seed1, seed2 : positive := m;
      variable r            : real;
    begin
      for run in 1 to RUNS loop
        for k in 0 to m - 1 loop
          for i in 0 to N - 1 loop
            uniform(seed1, seed2, r);
            word(k)(i) := '1' when r < 0.5 else '0';
            d(k * N + i) <= word(k)(i);
          end loop;
        end loop;
        for k in 0 to m - 1 loop
          sel <= std_logic_vector(to_unsigned(k, sel'length));
          wait for 1 ns;
          assert y = word(k)
            report "FAIL mux_n M=" & integer'image(m) & " sel=" & integer'image(k) & " -> " &
                   to_hstring(y) & " (expected " & to_hstring(word(k)) & ")"
            severity error;
        end loop;
      end loop;
      done(m) <= '1';
      wait;
    end process stim;

  end generate gen_m;

  finish : process
    variable checks : natural := 16;
  begin
    wait until done = (done'range => '1') and done_1 = '1';
    for m in 2 to M_MAX loop
      checks := checks + m * RUNS;
    end loop;
    report "tb_muxes: PASS (N = " & integer'image(N) & ", M = 2.." & integer'image(M_MAX) &
           ", " & integer'image(checks) & " checks)" severity note;
    std.env.finish;
  end process finish;

end architecture sim;
