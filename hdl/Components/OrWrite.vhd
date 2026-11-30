library ieee;
use ieee.std_logic_1164.all;

entity OrWrite	is port(In1, In2: in std_logic;
								output: out std_logic);
end;

architecture OrWrite	of OrWrite is
begin
	output <= In1 or In2;
end;