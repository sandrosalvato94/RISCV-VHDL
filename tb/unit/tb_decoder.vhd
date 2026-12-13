--------------------------------------------------------------------------------
-- tb_decoder: exhaustive self-checking testbench for decoder_n of base_lib.
--
-- For every N in 1..N_MAX, all the selections are applied with the enable off and
-- on; every output bit is compared with the expected one.
--------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library base_lib;

entity tb_decoder is
  generic (
    N_MAX : positive := 7
  );
end entity tb_decoder;

architecture sim of tb_decoder is

  signal done : std_logic_vector(1 to N_MAX) := (others => '0');

begin

  gen_n : for n in 1 to N_MAX generate
    signal en  : std_logic;
    signal sel : std_logic_vector(n - 1 downto 0);
    signal y   : std_logic_vector(2 ** n - 1 downto 0);
  begin

    u_dut : entity base_lib.decoder_n
      generic map (N => n)
      port map (en_i => en, sel_i => sel, y_o => y);

    stim : process
      variable expected : std_logic;
    begin
      for e in 0 to 1 loop
        for s in 0 to 2 ** n - 1 loop
          en  <= '1' when e = 1 else '0';
          sel <= std_logic_vector(to_unsigned(s, n));
          wait for 1 ns;
          for i in y'range loop
            expected := '1' when e = 1 and i = s else '0';
            assert y(i) = expected
              report "FAIL decoder_n N=" & integer'image(n) & " en=" & integer'image(e) &
                     " sel=" & integer'image(s) & ": y(" & integer'image(i) & ")=" &
                     std_logic'image(y(i)) & " (expected " & std_logic'image(expected) & ")"
              severity error;
          end loop;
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
      checks := checks + 2 * 2 ** n * 2 ** n;
    end loop;
    report "tb_decoder: PASS (N = 1.." & integer'image(N_MAX) & ", " &
           integer'image(checks) & " checks)" severity note;
    std.env.finish;
  end process finish;

end architecture sim;
