--------------------------------------------------------------------------------
-- ff_d: D flip-flop, rising edge, with asynchronous active-low reset,
-- synchronous clear and enable.
--
--   Priority: rst_ni, then clr_i, then en_i. Reset and clear both load RST_VAL.
--   rst_ni must come from rst_sync and never from combinational logic (a glitch
--   would reset the flip-flop): use clr_i to clear a register during operation.
--   The enable is described here, not with gates in front of d_i, so that the
--   synthesizer can map it to enable cells, multiplexers or clock gating.
--   Leaf primitive: every register of the design is built from it, so clock edge
--   and reset style are decided in this file only.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity ff_d is
  generic (
    RST_VAL : std_logic := '0'
  );
  port (
    clk_i  : in  std_logic;
    rst_ni : in  std_logic;
    clr_i  : in  std_logic := '0';
    en_i   : in  std_logic := '1';
    d_i    : in  std_logic;
    q_o    : out std_logic
  );
end entity ff_d;

architecture rtl of ff_d is
begin

  ff : process (clk_i, rst_ni)
  begin
    if rst_ni = '0' then
      q_o <= RST_VAL;
    elsif rising_edge(clk_i) then
      if clr_i = '1' then
        q_o <= RST_VAL;
      elsif en_i = '1' then
        q_o <= d_i;
      end if;
    end if;
  end process ff;

end architecture rtl;
