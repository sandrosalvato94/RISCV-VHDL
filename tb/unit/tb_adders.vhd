--------------------------------------------------------------------------------
-- tb_adders: self-checking testbench for half_adder, full_adder and rca_n of
-- base_lib.
--
-- half_adder, full_adder and rca_n for N in 1..N_MAX are checked exhaustively;
-- a 32-bit rca_n is checked on corner cases and random operands. The reference
-- is the numeric_std addition.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

library base_lib;

entity tb_adders is
  generic (
    N_MAX : positive := 6;
    RUNS  : positive := 10000
  );
end entity tb_adders;

architecture sim of tb_adders is

  signal done    : std_logic_vector(1 to N_MAX) := (others => '0');
  signal done_1  : std_logic := '0';
  signal done_32 : std_logic := '0';

  signal v            : std_logic_vector(2 downto 0) := "000"; -- c & b & a
  signal ha, fa       : std_logic_vector(1 downto 0);          -- carry & sum
  signal a32, b32     : std_logic_vector(31 downto 0) := (others => '0');
  signal s32          : std_logic_vector(31 downto 0);
  signal cin32, cout32 : std_logic := '0';

begin

  u_ha : entity base_lib.half_adder
    port map (a_i => v(0), b_i => v(1), s_o => ha(0), c_o => ha(1));

  u_fa : entity base_lib.full_adder
    port map (a_i => v(0), b_i => v(1), c_i => v(2), s_o => fa(0), c_o => fa(1));

  stim_1 : process
    variable a, b, c : natural;
  begin
    for i in 0 to 7 loop
      v <= std_logic_vector(to_unsigned(i, 3));
      a := i mod 2;
      b := (i / 2) mod 2;
      c := i / 4;
      wait for 1 ns;
      assert ha = std_logic_vector(to_unsigned(a + b, 2))
        report "FAIL half_adder c,b,a=" & to_string(v) & " -> " & to_string(ha) severity error;
      assert fa = std_logic_vector(to_unsigned(a + b + c, 2))
        report "FAIL full_adder c,b,a=" & to_string(v) & " -> " & to_string(fa) severity error;
    end loop;
    done_1 <= '1';
    wait;
  end process stim_1;

  gen_n : for n in 1 to N_MAX generate
    signal a, b, s : std_logic_vector(n - 1 downto 0);
    signal ci, co  : std_logic;
  begin

    u_dut : entity base_lib.rca_n
      generic map (N => n)
      port map (a_i => a, b_i => b, c_i => ci, s_o => s, c_o => co);

    stim : process
    begin
      for c in 0 to 1 loop
        for i in 0 to 2 ** n - 1 loop
          for j in 0 to 2 ** n - 1 loop
            a  <= std_logic_vector(to_unsigned(i, n));
            b  <= std_logic_vector(to_unsigned(j, n));
            ci <= '1' when c = 1 else '0';
            wait for 1 ns;
            assert (co & s) = std_logic_vector(to_unsigned(i + j + c, n + 1))
              report "FAIL rca_n N=" & integer'image(n) & ": " & integer'image(i) & " + " &
                     integer'image(j) & " + " & integer'image(c) & " -> " & to_string(co & s)
              severity error;
          end loop;
        end loop;
      end loop;
      done(n) <= '1';
      wait;
    end process stim;

  end generate gen_n;

  u_rca32 : entity base_lib.rca_n
    generic map (N => 32)
    port map (a_i => a32, b_i => b32, c_i => cin32, s_o => s32, c_o => cout32);

  stim_32 : process
    type corner_array_t is array (natural range <>) of std_logic_vector(31 downto 0);
    constant CORNER : corner_array_t := (
      x"00000000", x"00000001", x"7FFFFFFF", x"80000000", x"FFFFFFFF", x"55555555", x"AAAAAAAA");
    variable seed1, seed2 : positive := 3;

    procedure check(a, b : std_logic_vector(31 downto 0); c : std_logic) is
      variable expected : unsigned(32 downto 0);
    begin
      a32   <= a;
      b32   <= b;
      cin32 <= c;
      wait for 1 ns;
      expected := resize(unsigned(a), 33) + resize(unsigned(b), 33);
      if c = '1' then
        expected := expected + 1;
      end if;
      assert (cout32 & s32) = std_logic_vector(expected)
        report "FAIL rca_n N=32: " & to_hstring(a) & " + " & to_hstring(b) & " + " &
               std_logic'image(c) & " -> " & std_logic'image(cout32) & " " & to_hstring(s32)
        severity error;
    end procedure;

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
  begin
    for i in CORNER'range loop
      for j in CORNER'range loop
        check(CORNER(i), CORNER(j), '0');
        check(CORNER(i), CORNER(j), '1');
      end loop;
    end loop;
    for k in 1 to RUNS loop
      check(rand_slv, rand_slv, '0');
      check(rand_slv, rand_slv, '1');
    end loop;
    done_32 <= '1';
    wait;
  end process stim_32;

  finish : process
  begin
    wait until done = (done'range => '1') and done_1 = '1' and done_32 = '1';
    report "tb_adders: PASS (exhaustive N = 1.." & integer'image(N_MAX) &
           ", corner cases and " & integer'image(2 * RUNS) & " random sums with N = 32)"
      severity note;
    std.env.finish;
  end process finish;

end architecture sim;
