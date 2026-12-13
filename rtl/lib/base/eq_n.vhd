--------------------------------------------------------------------------------
-- eq_n: N-bit equality comparator. y_o = '1' when a_i = b_i.
--
--   One gate_xor2 per bit finds the differences, a nor_n checks there are none.
--   Levels (logic depth): clog2(N) + 2.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

library gates_lib;

entity eq_n is
  generic (
    N : positive := 32
  );
  port (
    a_i : in  std_logic_vector(N - 1 downto 0);
    b_i : in  std_logic_vector(N - 1 downto 0);
    y_o : out std_logic
  );
end entity eq_n;

architecture structural of eq_n is
  signal diff : std_logic_vector(N - 1 downto 0);
begin

  gen_bit : for i in 0 to N - 1 generate
    u_xor : entity gates_lib.gate_xor2 port map (a_i => a_i(i), b_i => b_i(i), y_o => diff(i));
  end generate gen_bit;

  u_nor : entity gates_lib.nor_n
    generic map (N => N)
    port map (a_i => diff, y_o => y_o);

end architecture structural;
