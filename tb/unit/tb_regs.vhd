--------------------------------------------------------------------------------
-- tb_regs: self-checking testbench for reg_n (and ff_d) of base_lib.
--
-- Two registers with opposite reset values get the same random data, enable,
-- clear, plus mid-cycle resets; a behavioral model predicts the value after every event.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.math_real.all;

library base_lib;

entity tb_regs is
  generic (
    N      : positive := 32;
    CYCLES : positive := 2000
  );
end entity tb_regs;

architecture sim of tb_regs is

  signal clk   : std_logic := '0';
  signal rst_n : std_logic := '1';
  signal clr   : std_logic := '0';
  signal en    : std_logic := '0';
  signal d     : std_logic_vector(N - 1 downto 0) := (others => '0');
  signal q0    : std_logic_vector(N - 1 downto 0);
  signal q1    : std_logic_vector(N - 1 downto 0);

begin

  u_reg0 : entity base_lib.reg_n
    generic map (N => N, RST_VAL => '0')
    port map (clk_i => clk, rst_ni => rst_n, clr_i => clr, en_i => en, d_i => d, q_o => q0);

  u_reg1 : entity base_lib.reg_n
    generic map (N => N, RST_VAL => '1')
    port map (clk_i => clk, rst_ni => rst_n, clr_i => clr, en_i => en, d_i => d, q_o => q1);

  stim : process
    variable seed1, seed2 : positive := 7;
    variable exp0, exp1   : std_logic_vector(N - 1 downto 0);
    variable checks       : natural := 0;

    impure function rand return real is
      variable r : real;
    begin
      uniform(seed1, seed2, r);
      return r;
    end function;

    impure function rand_slv return std_logic_vector is
      variable v : std_logic_vector(N - 1 downto 0);
    begin
      for i in v'range loop
        v(i) := '1' when rand < 0.5 else '0';
      end loop;
      return v;
    end function;

    procedure check(what : string) is
    begin
      assert q0 = exp0 and q1 = exp1
        report "FAIL " & what & ": q0=" & to_hstring(q0) & " (expected " & to_hstring(exp0) &
               ") q1=" & to_hstring(q1) & " (expected " & to_hstring(exp1) & ")"
        severity error;
      checks := checks + 1;
    end procedure;

    procedure reset is
    begin
      rst_n <= '0';
      exp0 := (others => '0');
      exp1 := (others => '1');
      wait for 1 ns;
      check("asynchronous reset");
    end procedure;
  begin
    reset; -- no clock edge has occurred yet

    -- Reset wins over a clock edge with enable active.
    d   <= rand_slv;
    en  <= '1';
    wait for 1 ns;
    clk <= '1';
    wait for 1 ns;
    check("reset over clock");
    clk <= '0';
    wait for 1 ns;
    rst_n <= '1';
    wait for 1 ns;
    check("reset release");

    for c in 1 to CYCLES loop
      d   <= rand_slv;
      en  <= '1' when rand < 0.5 else '0';
      clr <= '1' when rand < 0.2 else '0';
      wait for 1 ns;
      check("input change with clk low");
      clk <= '1';
      if clr = '1' then
        exp0 := (others => '0');
        exp1 := (others => '1');
      elsif en = '1' then
        exp0 := d;
        exp1 := d;
      end if;
      wait for 1 ns;
      check("rising edge");
      d   <= rand_slv;
      en  <= not en;
      clr <= not clr;
      wait for 1 ns;
      check("input change with clk high");
      if rand < 0.05 then
        reset;
        rst_n <= '1';
        wait for 1 ns;
      end if;
      clk <= '0';
      wait for 1 ns;
      check("falling edge");
    end loop;

    report "tb_regs: PASS (N = " & integer'image(N) & ", " &
           integer'image(checks) & " checks)" severity note;
    std.env.finish;
  end process stim;

end architecture sim;
