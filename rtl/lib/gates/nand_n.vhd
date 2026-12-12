--------------------------------------------------------------------------------
-- nand_n: N-input NAND, built as an and_n pyramid followed by an inverter.
--
--   A pyramid of 2-input NAND gates would NOT compute an N-input NAND
--   (every level would invert again), hence the final inverter.
--   Gates: N-1 gate_and2 + 1 gate_inv. Levels (logic depth): clog2(N) + 1.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity nand_n is
  generic (
    N : positive := 2
  );
  port (
    a_i : in  std_logic_vector(N - 1 downto 0);
    y_o : out std_logic
  );
end entity nand_n;

architecture structural of nand_n is
  signal and_y : std_logic;
begin

  u_and_n : entity work.and_n
    generic map (N => N)
    port map (a_i => a_i, y_o => and_y);

  u_inv : entity work.gate_inv
    port map (a_i => and_y, y_o => y_o);

end architecture structural;
