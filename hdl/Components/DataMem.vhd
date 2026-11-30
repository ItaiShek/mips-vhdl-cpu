library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- RAM memory with several positions to store data temporarily.
-- If MemRead is active, the specified memory position is read from.
-- If MemWrite is active, WriteData is written to the memory position at the clk transition.

entity DataMem is port(	clk,
								rst: in std_logic;
								Address: in std_logic_vector(31 downto 0);
								MemRead,
								MemWrite: in std_logic;
								WriteData: in std_logic_vector(31 downto 0);
								ReadData: out std_logic_vector(31 downto 0));
end;

architecture DataMem of DataMem is

type RAM_256x8 is array(0 to 255) of std_logic_vector(7 downto 0);	-- RAM size = 256*8bits
signal DM: RAM_256x8:=(others=>(others=>'0'));

signal inRange: boolean;	-- a whole word fits at Address
signal index: integer range 0 to 255;

begin
	inRange <= unsigned(Address) <= 252;
	index <= to_integer(unsigned(Address(7 downto 0)));

	process(clk, rst)
	begin
		if(rst='0')
		then
			DM <= (others=>(others=>'0'));
		elsif(clk'event and clk='1')
		then
			if(MemWrite='1' and inRange)	-- write to RAM
			then

				DM(index)		<= WriteData(31 downto 24);
				DM(index+1)	<= WriteData(23 downto 16);
				DM(index+2)	<= WriteData(15 downto 8);
				DM(index+3)	<= WriteData(7 downto 0);

			else null;
			end if;

		end if;
	end process;

	-- read from RAM asynchronously
	ReadData	<=	DM(index) & DM(index+1) & DM(index+2) & DM(index+3) when (MemRead='1' and inRange) else
					x"00000000";
	
end;