--------------------------------------------------------------------------------
-- mux_n: M-to-1 multiplexer of N-bit words, built as a pyramid of mux2_n.
--
--   The M words are packed in d_i, word 0 in the least significant bits:
--   word k is d_i((k + 1) * N - 1 downto k * N).
--   Level k of the pyramid is driven by sel_i(k); an unpaired last word passes
--   through. Muxes: M-1 mux2_n on clog2(M) levels.
--   If M is not a power of two, sel_i >= M is not a legal selection: the output
--   is then one of the input words, but which one is not specified.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

library gates_lib;
use gates_lib.gates_pkg.all;

entity mux_n is
  generic (
    N : positive                        := 32; -- word width
    M : integer range 2 to integer'high := 4   -- number of words
  );
  port (
    d_i   : in  std_logic_vector(M * N - 1 downto 0);
    sel_i : in  std_logic_vector(clog2(M) - 1 downto 0);
    y_o   : out std_logic_vector(N - 1 downto 0)
  );
end entity mux_n;

architecture structural of mux_n is

  -- All pyramid nodes, level after level (see gates_pkg); level 0 = inputs.
  type node_array_t is array (0 to node_count(M) - 1) of std_logic_vector(N - 1 downto 0);
  signal node : node_array_t;

begin

  gen_inputs : for j in 0 to M - 1 generate
    node(j) <= d_i((j + 1) * N - 1 downto j * N);
  end generate gen_inputs;

  gen_level : for k in 0 to clog2(M) - 1 generate
    constant W   : positive := level_width(M, k);      -- nodes in level k
    constant CUR : natural  := level_offset(M, k);     -- first node of level k
    constant NXT : natural  := level_offset(M, k + 1); -- first node of level k+1
  begin

    gen_pair : for j in 0 to W / 2 - 1 generate
      u_mux : entity work.mux2_n
        generic map (N => N)
        port map (
          a_i   => node(CUR + 2 * j),
          b_i   => node(CUR + 2 * j + 1),
          sel_i => sel_i(k),
          y_o   => node(NXT + j)
        );
    end generate gen_pair;

    gen_passthrough : if W mod 2 = 1 generate
      node(NXT + W / 2) <= node(CUR + W - 1);
    end generate gen_passthrough;

  end generate gen_level;

  y_o <= node(node_count(M) - 1);

end architecture structural;
