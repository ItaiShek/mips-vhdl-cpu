
--https://stackoverflow.com/questions/25331849/alu-control-logic-equation-on-mips-processor
--basic control for basic operation

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity alu is
	port(in1,in2:in std_logic_vector(31 downto 0);
			operation:in std_logic_vector(3 downto 0);
			result:out std_logic_vector(31 downto 0);
			zero:out std_logic);
end alu;

architecture behavioral  of alu is
signal result_t : std_logic_vector(31 downto 0);
begin

	result_t <=	(in1 and in2) when operation="0000" else													-- and
					(in1 or in2) when operation="0001" else													-- or
					(in1 nor in2) when Operation="1100" else													--	nor
					std_logic_vector(unsigned(in1) + unsigned(in2)) when operation="0010" else		--	add, addi
					std_logic_vector(unsigned(in1) - unsigned(in2)) when operation="0110" else		--	sub
					x"00000001" when (operation="0111" and signed(in1)<signed(in2)) else				--	slt
					x"00000000" when (operation="0111" and signed(in1)>signed(in2)) else				-- slt
					x"00000000";
	
	
	zero <= '1' WHEN result_t = x"00000000" else
	        '0';
	result <= result_t;
	
end architecture behavioral;
