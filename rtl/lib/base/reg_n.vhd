--------------------------------------------------------------------------------
-- reg_n: N-bit register, an array of N ff_d sharing reset, clear and enable.
--
--   Priority: rst_ni (asynchronous), then clr_i, then en_i (synchronous). Every
--   bit resets or clears to RST_VAL.
--   In a pipeline register, en_i = '0' is a stall and clr_i = '1' is a flush.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity reg_n is
  generic (
    N       : positive  := 32;
    RST_VAL : std_logic := '0'
  );
  port (
    clk_i  : in  std_logic;
    rst_ni : in  std_logic;
    clr_i  : in  std_logic := '0';
    en_i   : in  std_logic := '1';
    d_i    : in  std_logic_vector(N - 1 downto 0);
    q_o    : out std_logic_vector(N - 1 downto 0)
  );
end entity reg_n;

architecture structural of reg_n is
begin

  gen_bit : for i in 0 to N - 1 generate
    u_ff : entity work.ff_d
      generic map (RST_VAL => RST_VAL)
      port map (
        clk_i  => clk_i,
        rst_ni => rst_ni,
        clr_i  => clr_i,
        en_i   => en_i,
        d_i    => d_i(i),
        q_o    => q_o(i)
      );
  end generate gen_bit;

end architecture structural;
