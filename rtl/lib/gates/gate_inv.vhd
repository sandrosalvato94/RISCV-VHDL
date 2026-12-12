--------------------------------------------------------------------------------
-- gate_inv: inverter (NOT gate), used as the output stage of nand_n, nor_n, xnor_n.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity gate_inv is
  port (
    a_i : in  std_logic;
    y_o : out std_logic
  );
end entity gate_inv;

architecture rtl of gate_inv is
begin
  y_o <= not a_i;
end architecture rtl;
