--------------------------------------------------------------------------------
-- xnor_n: N-input XNOR, built as an xor_n pyramid followed by an inverter.
--
--   A pyramid of 2-input XNOR gates would NOT compute an N-input XNOR
--   (every level would invert again), hence the final inverter.
--   Gates: N-1 gate_xor2 + 1 gate_inv. Levels (logic depth): clog2(N) + 1.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity xnor_n is
  generic (
    N : positive := 2
  );
  port (
    a_i : in  std_logic_vector(N - 1 downto 0);
    y_o : out std_logic
  );
end entity xnor_n;

architecture structural of xnor_n is
  signal xor_y : std_logic;
begin

  u_xor_n : entity work.xor_n
    generic map (N => N)
    port map (a_i => a_i, y_o => xor_y);

  u_inv : entity work.gate_inv
    port map (a_i => xor_y, y_o => y_o);

end architecture structural;
