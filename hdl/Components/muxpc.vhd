library ieee;
use ieee.std_logic_1164.all;

entity muxpc is
	port(next_pc,branch_address:in std_logic_vector(31 downto 0);
			pcsrc:in std_logic;
			sel_address:out std_logic_vector(31 downto 0));
end muxpc;

architecture behavioral  of muxpc is
begin

	sel_address<=	next_pc when pcsrc='0' else
						branch_address;
	
end architecture;


--muxpc