--------------------------------------------------------------------------------
-- full_adder: adds two bits and a carry. Two half_adder and one gate_or2.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

library gates_lib;

entity full_adder is
  port (
    a_i : in  std_logic;
    b_i : in  std_logic;
    c_i : in  std_logic;
    s_o : out std_logic;
    c_o : out std_logic
  );
end entity full_adder;

architecture structural of full_adder is
  signal p  : std_logic; -- propagate: a xor b
  signal g  : std_logic; -- generate: a and b
  signal pc : std_logic; -- carry propagated from c_i
begin

  u_ha_ab : entity work.half_adder port map (a_i => a_i, b_i => b_i, s_o => p, c_o => g);
  u_ha_c  : entity work.half_adder port map (a_i => p, b_i => c_i, s_o => s_o, c_o => pc);
  u_carry : entity gates_lib.gate_or2 port map (a_i => g, b_i => pc, y_o => c_o);

end architecture structural;
