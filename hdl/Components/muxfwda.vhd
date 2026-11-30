library ieee;
use ieee.std_logic_1164.all;

entity muxfwda is
	port(reg1,reg2,reg3:in std_logic_vector(31 downto 0);
			forwarda:in std_logic_vector(1 downto 0);
			reg_out:out std_logic_vector(31 downto 0));
end muxfwda;

architecture behavioral  of muxfwda is
begin
with forwarda select
	reg_out <= reg1 when "00",
		reg2 when "01",
		reg3 when "10",
		(others =>'0') when others;		
	
end architecture;


--muxfwda