--------------------------------------------------------------------------------
-- and_n: N-input AND built as a pyramid of gate_and2 gates.
--
--   Level 0 holds the inputs; every level halves the number of nodes by
--   pairing adjacent ones in gate_and2 gates; an unpaired last node passes through.
--   Gates: N-1. Levels (logic depth): clog2(N). N = 1 gives y_o = a_i(0).
--
--   Example, N = 5:   a0 a1 a2 a3 a4
--                      \/    \/    |
--                       g     g     |
--                        \   /      |
--                          g        |
--                           \______/
--                               g -> y_o
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

use work.gates_pkg.all;

entity and_n is
  generic (
    N : positive := 2
  );
  port (
    a_i : in  std_logic_vector(N - 1 downto 0);
    y_o : out std_logic
  );
end entity and_n;

architecture structural of and_n is

  constant DEPTH : natural := clog2(N);

  -- All pyramid nodes, level after level: node j of level k is
  -- node(level_offset(N, k) + j). Level 0 holds the inputs.
  signal node : std_logic_vector(0 to node_count(N) - 1);

begin

  gen_inputs : for j in 0 to N - 1 generate
    node(j) <= a_i(j);
  end generate gen_inputs;

  gen_level : for k in 0 to DEPTH - 1 generate
    constant W   : positive := level_width(N, k);      -- nodes in level k
    constant CUR : natural  := level_offset(N, k);     -- first node of level k
    constant NXT : natural  := level_offset(N, k + 1); -- first node of level k+1
  begin

    gen_pair : for j in 0 to W / 2 - 1 generate
      u_gate : entity work.gate_and2
        port map (
          a_i => node(CUR + 2 * j),
          b_i => node(CUR + 2 * j + 1),
          y_o => node(NXT + j)
        );
    end generate gen_pair;

    gen_passthrough : if W mod 2 = 1 generate
      node(NXT + W / 2) <= node(CUR + W - 1);
    end generate gen_passthrough;

  end generate gen_level;

  y_o <= node(node_count(N) - 1);

end architecture structural;
