--------------------------------------------------------------------------------
-- gates_pkg: helper functions shared by the N-input gate pyramids of gates_lib.
--
-- An N-input pyramid is a tree of 2-input gates. Level 0 holds the N inputs;
-- each next level pairs adjacent nodes, and an unpaired last node is passed
-- through unchanged. The tree has clog2(N) levels of gates.
--------------------------------------------------------------------------------
package gates_pkg is

  -- Smallest d such that 2**d >= n (0 for n = 1).
  function clog2(n : positive) return natural;

  -- Number of nodes at level k of an n-input pyramid (level 0 = inputs).
  function level_width(n : positive; k : natural) return positive;

  -- Index of the first node of level k when all levels are stored one after
  -- the other in a flat vector (level 0 first).
  function level_offset(n : positive; k : natural) return natural;

  -- Total number of nodes of an n-input pyramid, inputs included.
  function node_count(n : positive) return positive;

end package gates_pkg;

package body gates_pkg is

  function clog2(n : positive) return natural is
    variable d : natural  := 0;
    variable p : positive := 1;
  begin
    while p < n loop
      p := p * 2;
      d := d + 1;
    end loop;
    return d;
  end function;

  function level_width(n : positive; k : natural) return positive is
    variable w : positive := n;
  begin
    for i in 1 to k loop
      w := (w + 1) / 2;
    end loop;
    return w;
  end function;

  function level_offset(n : positive; k : natural) return natural is
    variable off : natural := 0;
  begin
    for i in 0 to k - 1 loop
      off := off + level_width(n, i);
    end loop;
    return off;
  end function;

  function node_count(n : positive) return positive is
  begin
    return level_offset(n, clog2(n) + 1);
  end function;

end package body gates_pkg;
