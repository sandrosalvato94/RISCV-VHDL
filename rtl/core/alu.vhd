--------------------------------------------------------------------------------
-- alu: unita' aritmetico-logica combinatoria RV32I.
--
-- Esegue tutte le operazioni intere di RV32I (OP / OP-IMM), il calcolo degli
-- indirizzi (ADD) e LUI (PASS_B). I confronti per i branch sono fatti da
-- un'unita' dedicata nello stadio di decode/execute; qui c'e' solo SLT/SLTU.
-- Lo shift amount e' b(4 downto 0), come da specifica.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.rv_pkg.all;

entity alu is
  port (
    a_i    : in  word_t;
    b_i    : in  word_t;
    op_i   : in  alu_op_t;
    y_o    : out word_t;
    zero_o : out std_logic   -- '1' se y_o = 0
  );
end entity alu;

architecture rtl of alu is
  signal y : word_t;
begin

  process (all)
    variable shamt : natural range 0 to XLEN - 1;
  begin
    shamt := to_integer(unsigned(b_i(4 downto 0)));

    case op_i is
      when ALU_ADD    => y <= std_logic_vector(unsigned(a_i) + unsigned(b_i));
      when ALU_SUB    => y <= std_logic_vector(unsigned(a_i) - unsigned(b_i));
      when ALU_SLL    => y <= std_logic_vector(shift_left(unsigned(a_i), shamt));
      when ALU_SLT    =>
        y <= ZERO_WORD;
        if signed(a_i) < signed(b_i) then
          y(0) <= '1';
        end if;
      when ALU_SLTU   =>
        y <= ZERO_WORD;
        if unsigned(a_i) < unsigned(b_i) then
          y(0) <= '1';
        end if;
      when ALU_XOR    => y <= a_i xor b_i;
      when ALU_SRL    => y <= std_logic_vector(shift_right(unsigned(a_i), shamt));
      when ALU_SRA    => y <= std_logic_vector(shift_right(signed(a_i), shamt));
      when ALU_OR     => y <= a_i or b_i;
      when ALU_AND    => y <= a_i and b_i;
      when ALU_PASS_B => y <= b_i;
    end case;
  end process;

  y_o    <= y;
  zero_o <= '1' when y = ZERO_WORD else '0';

end architecture rtl;
