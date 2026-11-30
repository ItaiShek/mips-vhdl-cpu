library ieee;
use ieee.std_logic_1164.all;

-- Register that separates two pipeline stages.
-- The values that transition to the next stage are stored here temporarily.

entity MEMWB is port(clk, rst: in std_logic;
							MemToReg: in std_logic;
							ReadData: in std_logic_vector(31 downto 0);
							RegBankDst: in std_logic_vector(4 downto 0);
							RegWrite: in std_logic;
							Result: in std_logic_vector(31 downto 0);
							
							MemToReg_out: out std_logic;
							ReadData_out: out std_logic_vector(31 downto 0);
							RegBankDst_out: out std_logic_vector(4 downto 0);
							RegWrite_out: out std_logic;
							Result_out: out std_logic_vector(31 downto 0));
end;


architecture MEMWB of MEMWB is

signal signalMemToReg: std_logic;
signal signalReadData: std_logic_vector(31 downto 0);
signal signalRegBankDst: std_logic_vector(4 downto 0);
signal signalRegWrite: std_logic;
signal signalResult: std_logic_vector(31 downto 0);

begin
	process(clk, rst)
	begin
		if(rst='0')
		then
			signalMemToReg <= '0';
			signalReadData <= (others=>'0');
			signalRegBankDst <= (others=>'0');
			signalRegWrite <= '0';
			signalResult <= (others=>'0');
		elsif(clk'event and clk='1')
		then
			signalMemToReg <= MemToReg;
		   signalReadData <= ReadData;
		   signalRegBankDst <= RegBankDst;
		   signalRegWrite <= RegWrite;
		   signalResult <= Result;
		end if;
	end process;
	MemToReg_out <= signalMemToReg;
	ReadData_out <= signalReadData;
	RegBankDst_out <= signalRegBankDst;
	RegWrite_out <= signalRegWrite;
	Result_out <= signalResult;	
end;