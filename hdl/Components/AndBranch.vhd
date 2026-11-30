library ieee;
use ieee.std_logic_1164.all;

-- Determines if a branch should occur

entity AndBranch is port(Branch, Zero: in std_logic;
									Branch_out: out std_logic);
end;

architecture AndBranch of AndBranch is
begin
	Branch_out <= Branch and Zero;
end;