library ieee;
use ieee.std_logic_1164.all;

entity programcounter is
	port(	clk, rst:in std_logic;
			startFlag:in std_logic;
			pc_in:in std_logic_vector(31 downto 0);
			pc_write:in std_logic;
			pc_out:out std_logic_vector(31 downto 0));
end programcounter;

architecture behavioral  of programcounter is
begin

	process(clk, rst) is
	begin
		if(rst='0')
		then
			pc_out<=(others=>'0');
		elsif rising_edge(clk) then
			if pc_write='1' and startFlag='1' then
				pc_out<=pc_in;
			end if;
		end if;
	end process;
	
end architecture;			



--programcounter