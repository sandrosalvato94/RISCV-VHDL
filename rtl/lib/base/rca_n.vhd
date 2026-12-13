--------------------------------------------------------------------------------
-- rca_n: N-bit ripple-carry adder, a chain of N full_adder.
--
--   (c_o & s_o) = a_i + b_i + c_i. Smallest adder, but the carry crosses all the
--   N stages: use it for short words or as the baseline for faster adders.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity rca_n is
  generic (
    N : positive := 32
  );
  port (
    a_i : in  std_logic_vector(N - 1 downto 0);
    b_i : in  std_logic_vector(N - 1 downto 0);
    c_i : in  std_logic;
    s_o : out std_logic_vector(N - 1 downto 0);
    c_o : out std_logic
  );
end entity rca_n;

architecture structural of rca_n is
  signal carry : std_logic_vector(N downto 0); -- carry(i) enters stage i
begin

  carry(0) <= c_i;

  gen_stage : for i in 0 to N - 1 generate
    u_fa : entity work.full_adder
      port map (
        a_i => a_i(i),
        b_i => b_i(i),
        c_i => carry(i),
        s_o => s_o(i),
        c_o => carry(i + 1)
      );
  end generate gen_stage;

  c_o <= carry(N);

end architecture structural;
