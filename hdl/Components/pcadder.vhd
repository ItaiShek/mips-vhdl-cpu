LIBRARY ieee;
USE ieee.std_logic_1164.all;
USE ieee.std_logic_unsigned.all;

entity pcadder is 
port(pc: in std_logic_vector(31 downto 0);
next_pc:out std_logic_vector(31 downto 0));
end pcadder;

architecture behavioral  of pcadder is 
begin

	next_pc<=pc+4;

end architecture;




--pcadder