
--https://stackoverflow.com/questions/25331849/alu-control-logic-equation-on-mips-processor
--basic control for basic operation

library ieee;
use ieee.std_logic_1164.all;

entity alu_control is
	port(func:in std_logic_vector(5 downto 0);
			aluop:in std_logic_vector(1 downto 0);
			operation:out std_logic_vector(3 downto 0));
end alu_control;

architecture behavioral  of alu_control is
begin
	
	operation	<=	"0010" when aluop = "00" else								-- addi
						"0110" when aluop = "01" else								-- subtraction
						"0010" when aluop = "10" and func = "100000" else	-- add
						"0110" when aluop = "10" and func = "100010" else	-- sub                                
						"0000" when aluop = "10" and func = "100100" else	-- and
						"0001" when aluop = "10" and func = "100101" else	-- or
						"1100" when aluop = "10" and func = "100111" else	-- nor
						"0111" when aluop = "10" and func = "101010" else	-- set on less than						
						"0000";															-- and
	
end architecture behavioral;
