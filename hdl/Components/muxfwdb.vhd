library ieee;
use ieee.std_logic_1164.all;

entity muxfwdb is
	port(reg1,reg2,reg3:in std_logic_vector(31 downto 0);
			forwardb:in std_logic_vector(1 downto 0);
			reg_out:out std_logic_vector(31 downto 0));
end muxfwdb;

architecture behavioral  of muxfwdb is
begin
with forwardb select
	reg_out <= reg1 when "00",
		reg2 when "01",
		reg3 when "10",
		(others =>'0') when others;		
	
end architecture;


--muxfwdb