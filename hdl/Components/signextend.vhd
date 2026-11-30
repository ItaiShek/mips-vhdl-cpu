library ieee;
use ieee.std_logic_1164.all;

entity signextend is
	port (
		sign_in   : in std_logic_vector(15 downto 0);
		sign_out  : out std_logic_vector(31 downto 0));
end signextend;

architecture behavioral of signextend is
begin
	
	sign_out <= x"0000" & sign_in when sign_in(15)='0'
					 else
					x"FFFF" & sign_in;
	
end architecture;