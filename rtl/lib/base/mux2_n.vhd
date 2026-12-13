--------------------------------------------------------------------------------
-- mux2_n: N-bit 2-to-1 multiplexer, N mux2 sharing the select.
--
--   y_o = a_i when sel_i = '0', b_i when sel_i = '1'.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity mux2_n is
  generic (
    N : positive := 32
  );
  port (
    a_i   : in  std_logic_vector(N - 1 downto 0);
    b_i   : in  std_logic_vector(N - 1 downto 0);
    sel_i : in  std_logic;
    y_o   : out std_logic_vector(N - 1 downto 0)
  );
end entity mux2_n;

architecture structural of mux2_n is
begin

  gen_bit : for i in 0 to N - 1 generate
    u_mux : entity work.mux2
      port map (a_i => a_i(i), b_i => b_i(i), sel_i => sel_i, y_o => y_o(i));
  end generate gen_bit;

end architecture structural;
