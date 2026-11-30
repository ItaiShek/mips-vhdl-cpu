library ieee;
use ieee.std_logic_1164.all;

entity muxdst is
	port(ins_rt,rd_field:in std_logic_vector(4 downto 0);
			regdst:in std_logic;
			des_reg:out std_logic_vector(4 downto 0));
end muxdst;

architecture behavioral  of muxdst is
begin

	des_reg<=ins_rt when regdst='0' else
	rd_field;
	
end architecture;


--muxdst