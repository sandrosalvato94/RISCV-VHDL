--------------------------------------------------------------------------------
-- mux2: 1-bit 2-to-1 multiplexer. y_o = a_i when sel_i = '0', b_i when '1'.
--
--   Gates: 1 gate_inv, 2 gate_and2, 1 gate_or2.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

library gates_lib;

entity mux2 is
  port (
    a_i   : in  std_logic;
    b_i   : in  std_logic;
    sel_i : in  std_logic;
    y_o   : out std_logic
  );
end entity mux2;

architecture structural of mux2 is
  signal sel_n   : std_logic;
  signal a_gated : std_logic;
  signal b_gated : std_logic;
begin

  u_inv   : entity gates_lib.gate_inv  port map (a_i => sel_i, y_o => sel_n);
  u_and_a : entity gates_lib.gate_and2 port map (a_i => a_i, b_i => sel_n, y_o => a_gated);
  u_and_b : entity gates_lib.gate_and2 port map (a_i => b_i, b_i => sel_i, y_o => b_gated);
  u_or    : entity gates_lib.gate_or2  port map (a_i => a_gated, b_i => b_gated, y_o => y_o);

end architecture structural;
