library ieee;
use ieee.std_logic_1164.all;

entity shiftimm is
port (imm:in std_logic_vector(31 downto 0);
		branch_offset:out std_logic_vector(31 downto 0));
end shiftimm;

architecture behavioral of shiftimm is
begin

	branch_offset<= imm(29 downto 0) & "00";
	
end behavioral;

--shiftimm