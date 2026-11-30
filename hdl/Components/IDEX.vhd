library ieee;
use ieee.std_logic_1164.all;

-- Register that separates two pipeline stages.
-- The values that transition to the next stage are stored here temporarily.
-- If Flush is active, all values are set to zero, inserting a NOP instruction.

entity IDEX is port(clk, rst: in std_logic;
							ALUOp: in std_logic_vector(1 downto 0);
							ALUSrc: in std_logic;
							Branch: in std_logic;
							Flush: in std_logic;
							Imm: in std_logic_vector(31 downto 0);
							MemRead: in std_logic;
							MemToReg: in std_logic;
							MemWrite: in std_logic;
							NewPC: in std_logic_vector(31 downto 0);
							Rd: in std_logic_vector(4 downto 0);
							ReadData1: in std_logic_vector(31 downto 0);
							ReadData2: in std_logic_vector(31 downto 0);
							RegDst: in std_logic;
							RegWrite: in std_logic;
							Rs: in std_logic_vector(4 downto 0);
							Rt: in std_logic_vector(4 downto 0);
							
							ALUOp_out: out std_logic_vector(1 downto 0);
							ALUSrc_out: out std_logic;
							Branch_out: out std_logic;
							Imm_out: out std_logic_vector(31 downto 0);
							MemRead_out: out std_logic;
							MemToReg_out: out std_logic;
							MemWrite_out: out std_logic;
							NewPC_out: out std_logic_vector(31 downto 0);
							Rd_out: out std_logic_vector(4 downto 0);
							ReadData1_out: out std_logic_vector(31 downto 0);
							ReadData2_out: out std_logic_vector(31 downto 0);
							RegDst_out: out std_logic;
							RegWrite_out: out std_logic;
							Rs_out: out std_logic_vector(4 downto 0);
							Rt_out: out std_logic_vector(4 downto 0));
end;


architecture IDEX of IDEX is

signal signalALUOp: std_logic_vector(1 downto 0);
signal signalALUSrc: std_logic;
signal signalBranch: std_logic;
signal signalImm: std_logic_vector(31 downto 0);
signal signalMemRead: std_logic;
signal signalMemToReg: std_logic;
signal signalMemWrite: std_logic;
signal signalNewPC: std_logic_vector(31 downto 0);
signal signalRd: std_logic_vector(4 downto 0);
signal signalReadData1: std_logic_vector(31 downto 0);
signal signalReadData2: std_logic_vector(31 downto 0);
signal signalRegDst: std_logic;
signal signalRegWrite: std_logic;
signal signalRs: std_logic_vector(4 downto 0);
signal signalRt: std_logic_vector(4 downto 0);

begin
	process(clk, rst)
	begin
		if(rst='0')
		then
			signalALUOp <= (others=>'0');
		   signalALUSrc <= '0';
		   signalBranch <= '0';
		   signalImm <= (others=>'0');
		   signalMemRead <= '0';
		   signalMemToReg <= '0';
		   signalMemWrite <= '0';
			signalNewPC <= (others=>'0');
		   signalRd <= (others=>'0');
		   signalReadData1 <= (others=>'0');
		   signalReadData2 <= (others=>'0');
		   signalRegDst <= '0';
		   signalRegWrite <= '0';
		   signalRs <= (others=>'0');
		   signalRt <= (others=>'0');
		elsif(clk'event and clk='1')
		then
			if(Flush='1')
			then
				signalALUOp <= (others=>'0');
				signalALUSrc <= '0';
				signalBranch <= '0';
				signalImm <= (others=>'0');
				signalMemRead <= '0';
				signalMemToReg <= '0';
				signalMemWrite <= '0';
				signalNewPC <= (others=>'0');
				signalRd <= (others=>'0');
				signalReadData1 <= (others=>'0');
				signalReadData2 <= (others=>'0');
				signalRegDst <= '0';
				signalRegWrite <= '0';
				signalRs <= (others=>'0');
				signalRt <= (others=>'0');
			else
				signalALUOp <= ALUOp;
				signalALUSrc <= ALUSrc;
				signalBranch <= Branch;
				signalImm <= Imm;
				signalMemRead <= MemRead;
				signalMemToReg <= MemToReg;
				signalMemWrite <= MemWrite;
				signalNewPC <= NewPC;
				signalRd <= Rd;
				signalReadData1 <= ReadData1;
				signalReadData2 <= ReadData2;
				signalRegDst <= RegDst;
				signalRegWrite <= RegWrite;
				signalRs <= Rs;
				signalRt <= Rt;
			end if;
		end if;
	end process;
	ALUOp_out <= signalALUOp;
	ALUSrc_out <= signalALUSrc;
	Branch_out <= signalBranch;
	Imm_out <= signalImm;
	MemRead_out <= signalMemRead;
	MemToReg_out <= signalMemToReg;
	MemWrite_out <= signalMemWrite;
	NewPC_out <= signalNewPC;
	Rd_out <= signalRd;
	ReadData1_out <= signalReadData1;
	ReadData2_out <= signalReadData2;
	RegDst_out <= signalRegDst;
	RegWrite_out <= signalRegWrite;
	Rs_out <= signalRs;
	Rt_out <= signalRt;
end;