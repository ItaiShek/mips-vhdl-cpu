library ieee;
use ieee.std_logic_1164.all;

-- negates the value of the input

entity NotStall is port(Stall: in std_logic;
								Write_out: out std_logic);
end;

architecture NotStall of NotStall is
begin
	Write_out <= not(Stall);
end;

