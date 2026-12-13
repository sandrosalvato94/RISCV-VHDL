--------------------------------------------------------------------------------
-- half_adder: adds two bits. Gates: 1 gate_xor2, 1 gate_and2.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

library gates_lib;

entity half_adder is
  port (
    a_i : in  std_logic;
    b_i : in  std_logic;
    s_o : out std_logic;
    c_o : out std_logic
  );
end entity half_adder;

architecture structural of half_adder is
begin

  u_sum   : entity gates_lib.gate_xor2 port map (a_i => a_i, b_i => b_i, y_o => s_o);
  u_carry : entity gates_lib.gate_and2 port map (a_i => a_i, b_i => b_i, y_o => c_o);

end architecture structural;
