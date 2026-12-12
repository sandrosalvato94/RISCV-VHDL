--------------------------------------------------------------------------------
-- gate_xor2: 2-input XOR gate, leaf primitive of the xor_n pyramid.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity gate_xor2 is
  port (
    a_i : in  std_logic;
    b_i : in  std_logic;
    y_o : out std_logic
  );
end entity gate_xor2;

architecture rtl of gate_xor2 is
begin
  y_o <= a_i xor b_i;
end architecture rtl;
