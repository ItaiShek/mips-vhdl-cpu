library ieee;
use ieee.std_logic_1164.all;

entity OrFlush is port(Branch, Stall: in std_logic;
								Flush: out std_logic);
end;


architecture OrFlush of OrFlush is
begin
	Flush <= Branch or Stall;
end;