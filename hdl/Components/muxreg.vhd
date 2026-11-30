library ieee;
use ieee.std_logic_1164.all;

entity muxreg is
	port(reg1,reg2:in std_logic_vector(31 downto 0);
			alusrc:in std_logic;
			alu_operand:out std_logic_vector(31 downto 0));
end muxreg;

architecture behavioral  of muxreg is
begin

	alu_operand<=reg1 when alusrc='0' else
	reg2;
	
end architecture;



--muxreg