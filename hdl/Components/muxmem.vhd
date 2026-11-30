library ieee;
use ieee.std_logic_1164.all;

entity muxmem is
	port(alu_data,mem_data:in std_logic_vector(31 downto 0);
			memtoreg:in std_logic;
			writedata:out std_logic_vector(31 downto 0));
end muxmem;

architecture behavioral  of muxmem is
begin

	writedata<=alu_data when memtoreg='0' else
	mem_data;
	
end architecture;


--muxmem