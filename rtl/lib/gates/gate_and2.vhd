--------------------------------------------------------------------------------
-- gate_and2: 2-input AND gate, leaf primitive of the and_n pyramid.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity gate_and2 is
  port (
    a_i : in  std_logic;
    b_i : in  std_logic;
    y_o : out std_logic
  );
end entity gate_and2;

architecture rtl of gate_and2 is
begin
  y_o <= a_i and b_i;
end architecture rtl;
