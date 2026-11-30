library ieee;
use ieee.std_logic_1164.all;

-- Register that separates two pipeline stages.
-- The values that transition to the next stage are stored here temporarily.
-- If Flush is active, all values are set to zero, inserting a NOP instruction.

entity EXMEM is port(clk, rst: in std_logic;
							Branch: in std_logic;
							Flush: in std_logic;
							MemRead: in std_logic;
							MemToReg: in std_logic;
							MemWrite: in std_logic;
							ReadData2: in std_logic_vector(31 downto 0);
							RegBankDst: in std_logic_vector(4 downto 0);
							RegWrite: in std_logic;
							Result: in std_logic_vector(31 downto 0);
							Target: in std_logic_vector(31 downto 0);	-- output from AddBranch
							Zero: in std_logic;
							
							Branch_out: out std_logic;
							MemRead_out: out std_logic;
							MemToReg_out: out std_logic;
							MemWrite_out: out std_logic;
							ReadData2_out: out std_logic_vector(31 downto 0);
							RegBankDst_out: out std_logic_vector(4 downto 0);
							RegWrite_out: out std_logic;
							Result_out: out std_logic_vector(31 downto 0);
							Target_out: out std_logic_vector(31 downto 0);
							Zero_out: out std_logic);
end;


architecture EXMEM of EXMEM is

signal signalBranch: std_logic;
signal signalMemRead: std_logic;
signal signalMemToReg: std_logic;
signal signalMemWrite: std_logic;
signal signalReadData2: std_logic_vector(31 downto 0);
signal signalRegBankDst: std_logic_vector(4 downto 0);
signal signalRegWrite: std_logic;
signal signalResult: std_logic_vector(31 downto 0);
signal signalTarget: std_logic_vector(31 downto 0);
signal signalZero: std_logic;

begin
	process(clk, rst)
	begin
		if(rst='0')
		then
			signalBranch <= '0';
			signalMemRead <= '0';
			signalMemToReg <= '0';
			signalMemWrite <= '0';
			signalReadData2 <= (others=>'0');
			signalRegBankDst <= (others=>'0');
			signalRegWrite <= '0';
			signalResult <= (others=>'0');
			signalTarget <= (others=>'0');
			signalZero <= '0';
		elsif(clk'event and clk='1')
		then
			if(Flush='1')
			then
				signalBranch <= '0';
				signalMemRead <= '0';
				signalMemToReg <= '0';
				signalMemWrite <= '0';
				signalReadData2 <= (others=>'0');
				signalRegBankDst <= (others=>'0');
				signalRegWrite <= '0';
				signalResult <= (others=>'0');
				signalTarget <= (others=>'0');
				signalZero <= '0';
			else
				signalBranch <= Branch;
				signalMemRead <= MemRead;
				signalMemToReg <= MemToReg;
				signalMemWrite <= MemWrite;
				signalReadData2 <= ReadData2;
				signalRegBankDst <= RegBankDst;
				signalRegWrite <= RegWrite;
				signalResult <= Result;
				signalTarget <= Target;
				signalZero <= Zero;
			end if;
		end if;
	end process;

	Branch_out <= signalBranch;
	MemRead_out <= signalMemRead;
	MemToReg_out <= signalMemToReg;
	MemWrite_out <= signalMemWrite;
	ReadData2_out <= signalReadData2;
	RegBankDst_out <= signalRegBankDst;
	RegWrite_out <= signalRegWrite;
	Result_out <= signalResult;
	Target_out <= signalTarget;
	Zero_out <= signalZero;
	
end;

