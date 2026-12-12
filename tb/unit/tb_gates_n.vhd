--------------------------------------------------------------------------------
-- tb_gates_n: exhaustive self-checking testbench for the N-input gates of
-- gates_lib (and_n, or_n, xor_n, nand_n, nor_n, xnor_n).
--
-- For every N in 1..N_MAX, all 2**N input combinations are applied to the six
-- gates and each output is compared with a reference model that evaluates the
-- operator bit by bit (independent of the pyramid structure).
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library gates_lib;

entity tb_gates_n is
  generic (
    N_MAX : positive := 12
  );
end entity tb_gates_n;

architecture sim of tb_gates_n is

  type op_t is (OP_AND, OP_OR, OP_XOR, OP_NAND, OP_NOR, OP_XNOR);
  type op_outputs_t is array (op_t) of std_logic;

  -- Reference model: count the ones, then derive every operator from it.
  function ref_gate(v : std_logic_vector; op : op_t) return std_logic is
    variable ones : natural := 0;
    variable r    : boolean;
  begin
    for i in v'range loop
      if v(i) = '1' then
        ones := ones + 1;
      end if;
    end loop;
    case op is
      when OP_AND  => r := ones = v'length;
      when OP_OR   => r := ones > 0;
      when OP_XOR  => r := ones mod 2 = 1;
      when OP_NAND => r := ones /= v'length;
      when OP_NOR  => r := ones = 0;
      when OP_XNOR => r := ones mod 2 = 0;
    end case;
    if r then return '1'; else return '0'; end if;
  end function;

  signal done : std_logic_vector(1 to N_MAX) := (others => '0');

begin

  gen_n : for n in 1 to N_MAX generate
    signal a : std_logic_vector(n - 1 downto 0);
    signal y : op_outputs_t;
  begin

    u_and  : entity gates_lib.and_n  generic map (N => n) port map (a_i => a, y_o => y(OP_AND));
    u_or   : entity gates_lib.or_n   generic map (N => n) port map (a_i => a, y_o => y(OP_OR));
    u_xor  : entity gates_lib.xor_n  generic map (N => n) port map (a_i => a, y_o => y(OP_XOR));
    u_nand : entity gates_lib.nand_n generic map (N => n) port map (a_i => a, y_o => y(OP_NAND));
    u_nor  : entity gates_lib.nor_n  generic map (N => n) port map (a_i => a, y_o => y(OP_NOR));
    u_xnor : entity gates_lib.xnor_n generic map (N => n) port map (a_i => a, y_o => y(OP_XNOR));

    stim : process
      variable expected : std_logic;
    begin
      for v in 0 to 2 ** n - 1 loop
        a <= std_logic_vector(to_unsigned(v, n));
        wait for 1 ns;
        for op in op_t loop
          expected := ref_gate(a, op);
          assert y(op) = expected
            report "FAIL " & op_t'image(op) & " N=" & integer'image(n) &
                   " a=" & to_string(a) & " -> " & std_logic'image(y(op)) &
                   " (expected " & std_logic'image(expected) & ")"
            severity error;
        end loop;
      end loop;
      done(n) <= '1';
      wait;
    end process stim;

  end generate gen_n;

  finish : process
    variable checks : natural := 0;
  begin
    wait until done = (done'range => '1');
    for n in 1 to N_MAX loop
      checks := checks + 2 ** n * (op_t'pos(op_t'high) + 1);
    end loop;
    report "tb_gates_n: PASS (N = 1.." & integer'image(N_MAX) & ", " &
           integer'image(checks) & " checks)" severity note;
    std.env.finish;
  end process finish;

end architecture sim;
