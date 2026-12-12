--------------------------------------------------------------------------------
-- gate_or2: 2-input OR gate, leaf primitive of the or_n pyramid.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity gate_or2 is
  port (
    a_i : in  std_logic;
    b_i : in  std_logic;
    y_o : out std_logic
  );
end entity gate_or2;

architecture rtl of gate_or2 is
begin
  y_o <= a_i or b_i;
end architecture rtl;
