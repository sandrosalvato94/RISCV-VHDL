--------------------------------------------------------------------------------
-- tb_eq: self-checking testbench for eq_n of base_lib.
--
-- All the operand pairs for N in 1..N_MAX. With N = 32, random words are compared
-- with themselves, with a copy differing in one bit (every position) and with
-- another random word.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

library base_lib;

entity tb_eq is
  generic (
    N_MAX : positive := 6;
    RUNS  : positive := 200
  );
end entity tb_eq;

architecture sim of tb_eq is

  signal done    : std_logic_vector(1 to N_MAX) := (others => '0');
  signal done_32 : std_logic := '0';

  signal a32, b32 : std_logic_vector(31 downto 0) := (others => '0');
  signal y32      : std_logic;

begin

  gen_n : for n in 1 to N_MAX generate
    signal a, b : std_logic_vector(n - 1 downto 0);
    signal y    : std_logic;
  begin

    u_dut : entity base_lib.eq_n
      generic map (N => n)
      port map (a_i => a, b_i => b, y_o => y);

    stim : process
      variable expected : std_logic;
    begin
      for i in 0 to 2 ** n - 1 loop
        for j in 0 to 2 ** n - 1 loop
          a <= std_logic_vector(to_unsigned(i, n));
          b <= std_logic_vector(to_unsigned(j, n));
          wait for 1 ns;
          expected := '1' when i = j else '0';
          assert y = expected
            report "FAIL eq_n N=" & integer'image(n) & ": " & integer'image(i) & " = " &
                   integer'image(j) & " -> " & std_logic'image(y)
            severity error;
        end loop;
      end loop;
      done(n) <= '1';
      wait;
    end process stim;

  end generate gen_n;

  u_eq32 : entity base_lib.eq_n
    generic map (N => 32)
    port map (a_i => a32, b_i => b32, y_o => y32);

  stim_32 : process
    variable seed1, seed2 : positive := 5;
    variable word, other  : std_logic_vector(31 downto 0);

    impure function rand_slv return std_logic_vector is
      variable r : real;
      variable x : std_logic_vector(31 downto 0);
    begin
      for i in x'range loop
        uniform(seed1, seed2, r);
        x(i) := '1' when r < 0.5 else '0';
      end loop;
      return x;
    end function;

    procedure check(a, b : std_logic_vector(31 downto 0); expected : std_logic) is
    begin
      a32 <= a;
      b32 <= b;
      wait for 1 ns;
      assert y32 = expected
        report "FAIL eq_n N=32: " & to_hstring(a) & " = " & to_hstring(b) & " -> " &
               std_logic'image(y32) & " (expected " & std_logic'image(expected) & ")"
        severity error;
    end procedure;
  begin
    for k in 1 to RUNS loop
      word := rand_slv;
      check(word, word, '1');
      for i in word'range loop
        other    := word;
        other(i) := not other(i);
        check(word, other, '0');
      end loop;
      other := rand_slv;
      if other = word then
        check(word, other, '1');
      else
        check(word, other, '0');
      end if;
    end loop;
    done_32 <= '1';
    wait;
  end process stim_32;

  finish : process
  begin
    wait until done = (done'range => '1') and done_32 = '1';
    report "tb_eq: PASS (exhaustive N = 1.." & integer'image(N_MAX) & ", " &
           integer'image(RUNS * 34) & " checks with N = 32)" severity note;
    std.env.finish;
  end process finish;

end architecture sim;
