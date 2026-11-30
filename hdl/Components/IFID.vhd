library ieee;
use ieee.std_logic_1164.all;

-- Register that separates two pipeline stages.
-- The values that transition to the next stage are stored here temporarily if write is active.
-- If flush is active, all values are set to zero, inserting a NOP instruction.


entity IFID is port(	clk,
							rst: in std_logic;
							Flush: in std_logic;
							
							endFlagIn: in std_logic;
							endFlagOut: out std_logic;
							
							
							Instruction_in,
							NewPC_in: in std_logic_vector(31 downto 0);
							Write_in: in std_logic;
							Instruction_out,
							NewPC_out: out std_logic_vector(31 downto 0));
end;

architecture IFID of IFID is

signal tempInstruction, tempNewPC: std_logic_vector(31 downto 0);

begin
	process(clk, rst)
	begin
		if(rst='0')
		then
			tempInstruction <= (others=>'0');
			tempNewPC <= (others=>'0');			
		elsif(clk'event and clk='1')
		then	
			if(flush='1')
			then
				tempInstruction <= (others=>'0');
				tempNewPC <= (others=>'0');
						
			elsif(Write_in='1')
			then
				tempInstruction <= Instruction_in;
				tempNewPC <= NewPC_in;
				
			end if;
				
		end if;
	end process;
	
	Instruction_out <= tempInstruction;
	NewPC_out <= tempNewPC;
	
	endFlagOut <= endFlagIn;		
end;