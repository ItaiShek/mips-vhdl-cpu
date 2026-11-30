library ieee;
use ieee.std_logic_1164.all;
use std.textio.all;

-- Drives MIPS_LOGIC over its UART like the assembler does and checks the register dump.
-- SCENARIO is a text file with one command per line:
--   load NAME     send NAME.hex, wait for the dump and compare it with NAME.exp
--   send NAME     send NAME.hex without waiting for a dump
--   bytes HH ...  send raw bytes
--   reset         pulse rst (KEY3)
--   wait N        wait N clocks
--   quiet N       wait N clocks and fail if anything was sent back
--   leds BB       check LEDR(1 downto 0), e.g. "leds 11" = loaded and running; the rest must be 0

entity tb_mips is
	generic(
		SCENARIO: string := "";
		CLKS_PER_BIT: integer := 16);
end;

architecture sim of tb_mips is

constant CLK_PERIOD: time := 20 ns;
constant BIT_TIME: time := CLKS_PER_BIT * CLK_PERIOD;
constant DUMP_BYTES: natural := 128;
constant DUMP_TIMEOUT: time := (DUMP_BYTES * 10 * CLKS_PER_BIT + 200000) * CLK_PERIOD;

type byte_array is array(natural range <>) of std_logic_vector(7 downto 0);
type name_array is array(0 to 31) of string(1 to 5);
constant REG_NAMES: name_array := (
	"$zero", "$at  ", "$v0  ", "$v1  ", "$a0  ", "$a1  ", "$a2  ", "$a3  ",
	"$t0  ", "$t1  ", "$t2  ", "$t3  ", "$t4  ", "$t5  ", "$t6  ", "$t7  ",
	"$s0  ", "$s1  ", "$s2  ", "$s3  ", "$s4  ", "$s5  ", "$s6  ", "$s7  ",
	"$t8  ", "$t9  ", "$k0  ", "$k1  ", "$gp  ", "$sp  ", "$fp  ", "$ra  ");

signal clk: std_logic := '0';
signal rst: std_logic := '0';
signal rx: std_logic := '1';
signal tx: std_logic;
signal leds: std_logic_vector(17 downto 0);
signal finished: boolean := false;

signal received: byte_array(0 to 4095);
signal receivedCount: natural := 0;

begin

	clk <= not clk after CLK_PERIOD / 2 when not finished;

	dut: entity work.MIPS_LOGIC
		generic map(g_CLKS_PER_BIT => CLKS_PER_BIT)
		port map(clk => clk, rst => rst, RX_in => rx, TX_out => tx, LEDR => leds);

	receiver: process
		variable data: std_logic_vector(7 downto 0);
	begin
		wait until tx = '1';
		loop
			wait until tx = '0';
			wait for BIT_TIME * 1.5;
			for i in 0 to 7 loop
				data(i) := tx;
				wait for BIT_TIME;
			end loop;
			assert tx = '1' report "missing stop bit from the CPU" severity error;
			received(receivedCount) <= data;
			receivedCount <= receivedCount + 1;
		end loop;
	end process;

	main: process
		file script: text;
		variable status: file_open_status;
		variable l, token, arg: line;
		variable failures: natural := 0;
		variable count, base: natural;
		variable b: std_logic_vector(7 downto 0);
		variable ledBits: std_logic_vector(1 downto 0);
		variable good: boolean;

		procedure tick(n: natural) is
		begin
			for i in 1 to n loop
				wait until rising_edge(clk);
			end loop;
		end procedure;

		procedure pulseReset is
		begin
			rst <= '0';
			tick(5);
			rst <= '1';
			tick(5);
		end procedure;

		procedure sendByte(data: std_logic_vector(7 downto 0)) is
		begin
			rx <= '0';
			wait for BIT_TIME;
			for i in 0 to 7 loop
				rx <= data(i);
				wait for BIT_TIME;
			end loop;
			rx <= '1';
			wait for BIT_TIME;
		end procedure;

		procedure sendProgram(name: string) is
			file f: text;
			variable s: file_open_status;
			variable wl: line;
			variable w: std_logic_vector(31 downto 0);
			variable ok: boolean;
		begin
			file_open(s, f, name & ".hex", read_mode);
			assert s = open_ok report "cannot open " & name & ".hex" severity failure;
			while not endfile(f) loop
				readline(f, wl);
				if wl'length >= 8 then
					hread(wl, w, ok);
					assert ok report "bad word in " & name & ".hex" severity failure;
					sendByte(w(7 downto 0));
					sendByte(w(15 downto 8));
					sendByte(w(23 downto 16));
					sendByte(w(31 downto 24));
				end if;
			end loop;
			file_close(f);
		end procedure;

		procedure checkDump(name: string; first: natural) is
			file f: text;
			variable s: file_open_status;
			variable el: line;
			variable expected, actual: std_logic_vector(31 downto 0);
			variable ok: boolean;
			variable errors: natural := 0;
		begin
			file_open(s, f, name & ".exp", read_mode);
			assert s = open_ok report "cannot open " & name & ".exp" severity failure;
			for i in 0 to 31 loop
				readline(f, el);
				hread(el, expected, ok);
				assert ok report "bad value in " & name & ".exp" severity failure;
				actual := received(first + 4*i + 3) & received(first + 4*i + 2)
					& received(first + 4*i + 1) & received(first + 4*i);
				if actual /= expected then
					report name & ": " & REG_NAMES(i) & " = " & to_hstring(actual)
						& ", expected " & to_hstring(expected) severity error;
					errors := errors + 1;
				end if;
			end loop;
			file_close(f);
			if errors = 0 then
				report name & ": all 32 registers match";
			end if;
			failures := failures + errors;
		end procedure;

		procedure loadAndCheck(name: string) is
			variable first: natural;
		begin
			first := receivedCount;
			sendProgram(name);
			wait until receivedCount >= first + DUMP_BYTES for DUMP_TIMEOUT;
			if receivedCount < first + DUMP_BYTES then
				report name & ": no register dump, got " & integer'image(receivedCount - first) & " bytes"
					severity error;
				failures := failures + 1;
			else
				checkDump(name, first);
			end if;
		end procedure;

		function isSpace(c: character) return boolean is
		begin
			return c = ' ' or c = HT or c = CR;
		end function;

		procedure nextToken(variable src: inout line; variable result: out line) is
			variable c: character;
			variable acc: line := new string'("");
		begin
			while src /= null and src'length > 0 and isSpace(src(src'left)) loop
				read(src, c);
			end loop;
			while src /= null and src'length > 0 and not isSpace(src(src'left)) loop
				read(src, c);
				acc := new string'(acc.all & c);
			end loop;
			result := acc;
		end procedure;

	begin
		pulseReset;

		file_open(status, script, SCENARIO, read_mode);
		assert status = open_ok report "cannot open scenario " & SCENARIO severity failure;

		while not endfile(script) loop
			readline(script, l);
			nextToken(l, token);
			if token'length = 0 or token(token'left) = '#' then
				null;
			elsif token.all = "load" then
				nextToken(l, arg);
				loadAndCheck(arg.all);
			elsif token.all = "send" then
				nextToken(l, arg);
				sendProgram(arg.all);
			elsif token.all = "reset" then
				pulseReset;
			elsif token.all = "bytes" then
				loop
					hread(l, b, good);
					exit when not good;
					sendByte(b);
				end loop;
			elsif token.all = "wait" then
				read(l, count);
				tick(count);
			elsif token.all = "quiet" then
				read(l, count);
				base := receivedCount;
				tick(count);
				if receivedCount /= base then
					report "expected no output, got " & integer'image(receivedCount - base) & " bytes" severity error;
					failures := failures + 1;
				end if;
			elsif token.all = "leds" then
				read(l, ledBits, good);
				assert good report "leds needs two bits" severity failure;
				if leds /= (17 downto 2 => '0') & ledBits then
					report "LEDR = " & to_string(leds) & ", expected " & to_string(ledBits) & " in bits 1..0"
						severity error;
					failures := failures + 1;
				end if;
			else
				report "unknown command: " & token.all severity failure;
			end if;
		end loop;
		file_close(script);

		finished <= true;
		if failures = 0 then
			report "PASS";
		else
			report integer'image(failures) & " failure(s)" severity failure;
		end if;
		std.env.finish;
	end process;

end;
