--------------------------------------------------------------------------------
-- rv_pkg: costanti, tipi e codifiche dell'ISA RV32IM condivisi da tutto il core.
--
-- Riferimento: The RISC-V Instruction Set Manual, Volume I (Unprivileged ISA),
-- capitoli RV32I e "M" Standard Extension.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

package rv_pkg is

  ------------------------------------------------------------------------------
  -- Parametri generali
  ------------------------------------------------------------------------------
  constant XLEN      : natural := 32;  -- larghezza dei registri
  constant REG_COUNT : natural := 32;  -- x0..x31
  constant REG_ADDR_W: natural := 5;

  subtype word_t     is std_logic_vector(XLEN - 1 downto 0);
  subtype reg_addr_t is std_logic_vector(REG_ADDR_W - 1 downto 0);
  subtype opcode_t   is std_logic_vector(6 downto 0);
  subtype funct3_t   is std_logic_vector(2 downto 0);
  subtype funct7_t   is std_logic_vector(6 downto 0);

  constant ZERO_WORD : word_t := (others => '0');

  ------------------------------------------------------------------------------
  -- Opcode principali (instr[6:0])
  ------------------------------------------------------------------------------
  constant OPC_LUI    : opcode_t := "0110111";
  constant OPC_AUIPC  : opcode_t := "0010111";
  constant OPC_JAL    : opcode_t := "1101111";
  constant OPC_JALR   : opcode_t := "1100111";
  constant OPC_BRANCH : opcode_t := "1100011";
  constant OPC_LOAD   : opcode_t := "0000011";
  constant OPC_STORE  : opcode_t := "0100011";
  constant OPC_OP_IMM : opcode_t := "0010011";
  constant OPC_OP     : opcode_t := "0110011";  -- anche RV32M (funct7 = 0000001)
  constant OPC_FENCE  : opcode_t := "0001111";
  constant OPC_SYSTEM : opcode_t := "1110011";

  ------------------------------------------------------------------------------
  -- funct3
  ------------------------------------------------------------------------------
  -- OP / OP-IMM
  constant F3_ADD_SUB : funct3_t := "000";
  constant F3_SLL     : funct3_t := "001";
  constant F3_SLT     : funct3_t := "010";
  constant F3_SLTU    : funct3_t := "011";
  constant F3_XOR     : funct3_t := "100";
  constant F3_SRL_SRA : funct3_t := "101";
  constant F3_OR      : funct3_t := "110";
  constant F3_AND     : funct3_t := "111";
  -- BRANCH
  constant F3_BEQ     : funct3_t := "000";
  constant F3_BNE     : funct3_t := "001";
  constant F3_BLT     : funct3_t := "100";
  constant F3_BGE     : funct3_t := "101";
  constant F3_BLTU    : funct3_t := "110";
  constant F3_BGEU    : funct3_t := "111";
  -- LOAD / STORE
  constant F3_B       : funct3_t := "000";
  constant F3_H       : funct3_t := "001";
  constant F3_W       : funct3_t := "010";
  constant F3_BU      : funct3_t := "100";
  constant F3_HU      : funct3_t := "101";
  -- RV32M (opcode OP, funct7 = F7_MULDIV)
  constant F3_MUL     : funct3_t := "000";
  constant F3_MULH    : funct3_t := "001";
  constant F3_MULHSU  : funct3_t := "010";
  constant F3_MULHU   : funct3_t := "011";
  constant F3_DIV     : funct3_t := "100";
  constant F3_DIVU    : funct3_t := "101";
  constant F3_REM     : funct3_t := "110";
  constant F3_REMU    : funct3_t := "111";

  ------------------------------------------------------------------------------
  -- funct7
  ------------------------------------------------------------------------------
  constant F7_BASE    : funct7_t := "0000000";
  constant F7_ALT     : funct7_t := "0100000";  -- SUB, SRA, SRAI
  constant F7_MULDIV  : funct7_t := "0000001";

  ------------------------------------------------------------------------------
  -- Operazioni della ALU (RV32I). Le operazioni M sono in un'unita' separata.
  ------------------------------------------------------------------------------
  type alu_op_t is (
    ALU_ADD,     -- a + b
    ALU_SUB,     -- a - b
    ALU_SLL,     -- a << b[4:0]
    ALU_SLT,     -- (signed a < signed b) ? 1 : 0
    ALU_SLTU,    -- (unsigned a < unsigned b) ? 1 : 0
    ALU_XOR,     -- a xor b
    ALU_SRL,     -- a >> b[4:0] (logico)
    ALU_SRA,     -- a >> b[4:0] (aritmetico)
    ALU_OR,      -- a or b
    ALU_AND,     -- a and b
    ALU_PASS_B   -- b (usata per LUI)
  );

end package rv_pkg;
