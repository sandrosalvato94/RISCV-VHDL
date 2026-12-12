--------------------------------------------------------------------------------
-- tb_alu: testbench self-checking della ALU.
--
-- 1) Vettori diretti con risultati attesi scritti a mano (casi limite:
--    overflow, segno, shift di 0 e 31, confronti signed/unsigned).
-- 2) Test casuali confrontati con un modello di riferimento scritto in modo
--    indipendente (shift bit per bit, confronti via bit di segno).
-- Termina con "PASS" oppure con un errore (exit code /= 0).
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

use work.rv_pkg.all;

entity tb_alu is
end entity tb_alu;

architecture sim of tb_alu is

  signal a, b, y : word_t;
  signal op      : alu_op_t;
  signal zero    : std_logic;

  constant N_RANDOM : natural := 2000;

  ------------------------------------------------------------------------------
  -- Modello di riferimento
  ------------------------------------------------------------------------------
  function ref_shift(x : word_t; sh : natural; left : boolean; arith : boolean)
    return word_t is
    variable r    : word_t := x;
    variable fill : std_logic;
  begin
    for i in 1 to sh loop
      if left then
        r := r(XLEN - 2 downto 0) & '0';
      else
        if arith then fill := r(XLEN - 1); else fill := '0'; end if;
        r := fill & r(XLEN - 1 downto 1);
      end if;
    end loop;
    return r;
  end function;

  function ref_ltu(x, z : word_t) return boolean is
  begin
    for i in XLEN - 1 downto 0 loop
      if x(i) /= z(i) then
        return z(i) = '1';
      end if;
    end loop;
    return false;
  end function;

  function ref_lt(x, z : word_t) return boolean is
  begin
    if x(XLEN - 1) /= z(XLEN - 1) then
      return x(XLEN - 1) = '1';  -- negativo < positivo
    end if;
    return ref_ltu(x, z);        -- stesso segno: confronto unsigned
  end function;

  function bool2word(c : boolean) return word_t is
  begin
    if c then return (0 => '1', others => '0'); end if;
    return ZERO_WORD;
  end function;

  function ref_alu(x, z : word_t; o : alu_op_t) return word_t is
    variable sh : natural := to_integer(unsigned(z(4 downto 0)));
  begin
    case o is
      when ALU_ADD    => return std_logic_vector(unsigned(x) + unsigned(z));
      when ALU_SUB    => return std_logic_vector(unsigned(x) + unsigned(not z) + 1);
      when ALU_SLL    => return ref_shift(x, sh, true, false);
      when ALU_SLT    => return bool2word(ref_lt(x, z));
      when ALU_SLTU   => return bool2word(ref_ltu(x, z));
      when ALU_XOR    => return x xor z;
      when ALU_SRL    => return ref_shift(x, sh, false, false);
      when ALU_SRA    => return ref_shift(x, sh, false, true);
      when ALU_OR     => return x or z;
      when ALU_AND    => return x and z;
      when ALU_PASS_B => return z;
    end case;
  end function;

begin

  dut : entity work.alu
    port map (a_i => a, b_i => b, op_i => op, y_o => y, zero_o => zero);

  stim : process
    variable errors : natural := 0;
    variable seed1  : positive := 42;
    variable seed2  : positive := 7;
    variable r      : real;

    procedure check(x, z : word_t; o : alu_op_t; expected : word_t) is
      variable exp_zero : std_logic;
    begin
      a  <= x;
      b  <= z;
      op <= o;
      wait for 1 ns;
      if expected = ZERO_WORD then exp_zero := '1'; else exp_zero := '0'; end if;
      if y /= expected or zero /= exp_zero then
        errors := errors + 1;
        report "FAIL " & alu_op_t'image(o) &
               " a=" & to_hstring(x) & " b=" & to_hstring(z) &
               " -> y=" & to_hstring(y) & " zero=" & std_logic'image(zero) &
               " (atteso " & to_hstring(expected) & ")"
          severity error;
      end if;
    end procedure;

    impure function rand_word return word_t is
      variable w : word_t;
    begin
      for i in 0 to 3 loop
        uniform(seed1, seed2, r);
        w(8 * i + 7 downto 8 * i) :=
          std_logic_vector(to_unsigned(integer(floor(r * 256.0)) mod 256, 8));
      end loop;
      return w;
    end function;

    variable x, z : word_t;
  begin
    -- ---------------- vettori diretti ----------------
    check(x"00000001", x"00000002", ALU_ADD,  x"00000003");
    check(x"FFFFFFFF", x"00000001", ALU_ADD,  x"00000000");  -- wrap-around
    check(x"7FFFFFFF", x"00000001", ALU_ADD,  x"80000000");  -- overflow signed
    check(x"00000000", x"00000001", ALU_SUB,  x"FFFFFFFF");
    check(x"12345678", x"12345678", ALU_SUB,  x"00000000");
    check(x"00000001", x"0000001F", ALU_SLL,  x"80000000");
    check(x"0000000F", x"FFFFFFE4", ALU_SLL,  x"000000F0");  -- usa solo b[4:0]=4
    check(x"80000000", x"0000001F", ALU_SRL,  x"00000001");
    check(x"80000000", x"0000001F", ALU_SRA,  x"FFFFFFFF");
    check(x"F0000000", x"00000004", ALU_SRA,  x"FF000000");
    check(x"70000000", x"00000004", ALU_SRA,  x"07000000");
    check(x"DEADBEEF", x"00000000", ALU_SRA,  x"DEADBEEF");  -- shift di 0
    check(x"FFFFFFFF", x"00000001", ALU_SLT,  x"00000001");  -- -1 < 1
    check(x"FFFFFFFF", x"00000001", ALU_SLTU, x"00000000");  -- 0xFFFFFFFF > 1
    check(x"80000000", x"7FFFFFFF", ALU_SLT,  x"00000001");
    check(x"00000005", x"00000005", ALU_SLT,  x"00000000");
    check(x"00000000", x"00000001", ALU_SLTU, x"00000001");
    check(x"F0F0F0F0", x"FF00FF00", ALU_XOR,  x"0FF00FF0");
    check(x"F0F0F0F0", x"0F0F0F0F", ALU_OR,   x"FFFFFFFF");
    check(x"F0F0F0F0", x"0F0F0F0F", ALU_AND,  x"00000000");
    check(x"AAAAAAAA", x"12345000", ALU_PASS_B, x"12345000");

    -- ---------------- test casuali ----------------
    for i in 1 to N_RANDOM loop
      x := rand_word;
      z := rand_word;
      for o in alu_op_t loop
        check(x, z, o, ref_alu(x, z, o));
      end loop;
    end loop;

    if errors = 0 then
      report "tb_alu: PASS (" & integer'image(21 + N_RANDOM * (alu_op_t'pos(alu_op_t'high) + 1)) &
             " controlli)" severity note;
    else
      report "tb_alu: FAIL (" & integer'image(errors) & " errori)" severity failure;
    end if;
    std.env.finish;
  end process;

end architecture sim;
