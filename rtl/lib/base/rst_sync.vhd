--------------------------------------------------------------------------------
-- rst_sync: reset synchronizer, asynchronous assertion, synchronous release.
--
--   rst_no goes low as soon as rst_ni does, even without a clock, and goes high
--   on the STAGES-th rising edge after rst_ni is released. All the registers
--   then leave reset in the same cycle. One instance, at the top of the core.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity rst_sync is
  generic (
    STAGES : integer range 2 to integer'high := 2
  );
  port (
    clk_i  : in  std_logic;
    rst_ni : in  std_logic; -- external reset, asynchronous
    rst_no : out std_logic  -- reset for the design, released on clk_i
  );
end entity rst_sync;

architecture structural of rst_sync is
  signal chain : std_logic_vector(0 to STAGES);
begin

  chain(0) <= '1';

  gen_stage : for i in 0 to STAGES - 1 generate
    u_ff : entity work.ff_d
      port map (clk_i => clk_i, rst_ni => rst_ni, d_i => chain(i), q_o => chain(i + 1));
  end generate gen_stage;

  rst_no <= chain(STAGES);

end architecture structural;
