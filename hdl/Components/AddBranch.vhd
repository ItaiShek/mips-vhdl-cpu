library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;

-- Adds the branch offset to the PC+4 to obtain the destination branch address,
-- in case it is a branch instruction.

entity AddBranch is port(In1, In2: in std_logic_vector(31 downto 0);
									output: out std_logic_vector(31 downto 0));
end;

architecture AddBranch of AddBranch is
begin
	output <= In1 + In2;
end;