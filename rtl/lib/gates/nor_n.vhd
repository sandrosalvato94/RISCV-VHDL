--------------------------------------------------------------------------------
-- nor_n: N-input NOR, built as an or_n pyramid followed by an inverter.
--
--   A pyramid of 2-input NOR gates would NOT compute an N-input NOR
--   (every level would invert again), hence the final inverter.
--   Gates: N-1 gate_or2 + 1 gate_inv. Levels (logic depth): clog2(N) + 1.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity nor_n is
  generic (
    N : positive := 2
  );
  port (
    a_i : in  std_logic_vector(N - 1 downto 0);
    y_o : out std_logic
  );
end entity nor_n;

architecture structural of nor_n is
  signal or_y : std_logic;
begin

  u_or_n : entity work.or_n
    generic map (N => N)
    port map (a_i => a_i, y_o => or_y);

  u_inv : entity work.gate_inv
    port map (a_i => or_y, y_o => y_o);

end architecture structural;
