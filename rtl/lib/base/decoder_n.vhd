--------------------------------------------------------------------------------
-- decoder_n: N-to-2**N one-hot decoder with enable.
--
--   y_o(i) = '1' only when en_i = '1' and sel_i = i; all zeros when en_i = '0'.
--   Each output is an and_n of the enable and of the N select bits, each taken
--   true or inverted according to the binary value of i.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

library gates_lib;

entity decoder_n is
  generic (
    N : positive := 5 -- select width
  );
  port (
    en_i  : in  std_logic;
    sel_i : in  std_logic_vector(N - 1 downto 0);
    y_o   : out std_logic_vector(2 ** N - 1 downto 0)
  );
end entity decoder_n;

architecture structural of decoder_n is
  signal sel_n : std_logic_vector(N - 1 downto 0);
begin

  gen_inv : for b in 0 to N - 1 generate
    u_inv : entity gates_lib.gate_inv port map (a_i => sel_i(b), y_o => sel_n(b));
  end generate gen_inv;

  gen_out : for i in 0 to 2 ** N - 1 generate
    signal term : std_logic_vector(N downto 0);
  begin

    term(N) <= en_i;

    gen_bit : for b in 0 to N - 1 generate
      gen_one : if (i / 2 ** b) mod 2 = 1 generate
        term(b) <= sel_i(b);
      end generate gen_one;
      gen_zero : if (i / 2 ** b) mod 2 = 0 generate
        term(b) <= sel_n(b);
      end generate gen_zero;
    end generate gen_bit;

    u_and : entity gates_lib.and_n
      generic map (N => N + 1)
      port map (a_i => term, y_o => y_o(i));

  end generate gen_out;

end architecture structural;
