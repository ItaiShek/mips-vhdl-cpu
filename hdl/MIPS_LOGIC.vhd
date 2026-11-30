library ieee;
use ieee.std_logic_1164.all;

entity MIPS_LOGIC is
	generic(g_CLKS_PER_BIT: integer := 5208);	-- 50 MHz / 9600 baud, must match the assembler
	port(	clk, rst: in std_logic;
									RX_in: in std_logic;
									TX_out: out std_logic;
									LEDR: out std_logic_vector(17 downto 0));	-- 0: program loaded, 1: running
end;

architecture MIPS_LOGIC of MIPS_LOGIC is
-- Outputs from every component

-- MuxPc
signal newPC: std_logic_vector(31 downto 0);	-- MuxPc to PC

-- PC
signal address: std_logic_vector(31 downto 0); -- PC to InsMem and PCAdder

-- InstMem
signal instruction_IFID_in: std_logic_vector(31 downto 0); -- InstMem to IF/ID
signal instruction_endFlag: std_logic; -- endFlag to IFID
signal startFlag: std_logic;
signal loadReset: std_logic; -- new program loading
signal programLoaded: std_logic;
signal cpuRst: std_logic; -- KEY3 or loadReset, active low

-- PCAdder
signal PC_4: std_logic_vector(31 downto 0);	-- PCAdder to IF/ID and MuxPC

-- IF/ID
signal instruction_IFID_out: std_logic_vector(31 downto 0); -- IF/ID to 
signal IFID_NewPC_out: std_logic_vector(31 downto 0); -- IF/ID to ID/EX
signal IFID_endFlag: std_logic; -- endFlag to RegBank

-- OrWrite
signal writePC: std_logic;	-- OrWrite to PC and IF/ID

-- AndBranch
signal branch: std_logic; -- AndBranch to ExMEM, OrFlush, IF/ID, OrWrite, MuxPC

-- NotStall
signal sigNotStall: std_logic; -- NotStall to OrWrite

-- HazardDetectionUnit
signal stall: std_logic; -- HazardDetection to NotStall and OrFlush

-- OrFlush
signal sigorFlush: std_logic; -- OrFlush to ID/EX

-- SignExtend
signal signEx: std_logic_vector(31 downto 0); -- SignExtend to ID/EX

-- Registers
signal readData1, readData2: std_logic_vector(31 downto 0); -- Registers to ID/EX

-- MuxFwdA
signal sigMuxFwdA: std_logic_vector(31 downto 0); -- MuxFwdA to ALU

-- MuxFwdB
signal sigMuxFwdB: std_logic_vector(31 downto 0); -- MuxFwdB to MuxReg

-- MuxReg
signal sigMuxReg: std_logic_vector(31 downto 0); -- MuxReg to ALU

-- ALUControl
signal operation: std_logic_vector(3 downto 0); -- operation to ALU

-- ALU
signal result : std_logic_vector(31 downto 0); -- ALU to ExMem
signal zero: std_logic; -- ALU to ExMem

-- ShiftImm
signal shiftLeft: std_logic_vector(31 downto 0); -- ShiftImm to AddBranch

-- AddBranch
signal sigaddBranch: std_logic_vector(31 downto 0);-- AddBranch to ExMem

-- MuxDst
signal sigmuxDst: std_logic_vector(4 downto 0); -- MuxDst to ExMem

-- ForwardingUnit
signal FwdA, FwdB: std_logic_vector(1 downto 0); -- ForwardingUnit to MuxFwdA and MuxFwdB

-- DataMem
signal readData: std_logic_vector(31 downto 0); -- Data to Mem/WB

-- MuxMem
signal sigmuxMem: std_logic_vector(31 downto 0); -- MuxMem to MuxFwdA, MuxFwdB and registers

-- Control
signal control_ALUOP: std_logic_vector(1 downto 0); -- Control to ID/EX
signal control_ALUSrc, control_Branch, control_memRead, control_MemToReg, control_MemWrite, control_RegDst, control_RegWrite: std_logic; -- Control to ID/EX

-- ID/EX
signal IDEX_ALUOP: std_logic_vector(1 downto 0); -- ID/EX to ALUControl
signal IDEX_ALUSrc: std_logic; -- ID/EX to MuxReg
signal IDEX_Branch, IDEX_MemToReg, IDEX_MemWrite: std_logic; -- ID/EX to ExMem
signal IDEX_memRead: std_logic; -- ID/EX to ExMem and HazardDetectionUnit
signal IDEX_NewPC: std_logic_vector(31 downto 0); -- ID/EX to AddBranch
signal IDEX_ReadData1, IDEX_ReadData2: std_logic_vector(31 downto 0); -- ID/EX to MuxFwdA and MuxFwdB
signal IDEX_RegDst: std_logic; -- ID/EX to MuxDst
signal IDEX_RegWrite: std_logic; -- ID/EX to ExMem
signal IDEX_Imm: std_logic_vector(31 downto 0); -- ID/EX to ALUControl, MuxReg, ShiftImm
signal IDEX_Rd: std_logic_vector(4 downto 0); -- ID/EX to MuxDst
signal IDEX_Rs: std_logic_vector(4 downto 0); -- ID/EX to ForwardingUnit
signal IDEX_Rt: std_logic_vector(4 downto 0); -- ID/EX to ForwardingUnit, MuxDst, HazardDetectionUnit

-- ExMem
signal ExMem_Branch: std_logic; -- ExMem to AndBranch
signal ExMem_MemRead: std_logic; -- ExMem to DataMem
signal ExMem_MemToReg: std_logic; -- ExMem to Mem/WB
signal ExMem_MemWrite: std_logic; -- ExMem to DataMem 
signal ExMem_ReadData2: std_logic_vector(31 downto 0); -- ExMem to Mem/WB
signal ExMem_RegBankDst: std_logic_vector(4 downto 0); -- ExMem to Mem/WB
signal ExMem_RegWrite: std_logic; -- ExMem to Mem/WB
signal ExMem_Result: std_logic_vector(31 downto 0); -- ExMem to Mem/WB
signal ExMem_Target: std_logic_vector(31 downto 0); -- ExMem to MuxPC
signal ExMem_Zero: std_logic; -- ExMem to AndBranch

-- Mem/WB
signal MEMWB_MemToReg: std_logic; -- Mem/WB to MuxMem
signal MEMWB_ReadData: std_logic_vector(31 downto 0); -- Mem/WB to MuxMem
signal MEMWB_RegBankDst: std_logic_vector(4 downto 0); -- Mem/WB to ForwardingUnit and Registers
signal MEMWB_RegWrite: std_logic; -- Mem/WB to ForwardingUnit and Registers
signal MEMWB_Result: std_logic_vector(31 downto 0); -- Mem/WB to MuxMem





-- MuxPc
component muxpc is
	port(next_pc,branch_address:in std_logic_vector(31 downto 0);
			pcsrc:in std_logic;
			sel_address:out std_logic_vector(31 downto 0));
end component;

-- PC
component programcounter is
	port(	clk, rst:in std_logic;
	startFlag:in std_logic;
			pc_in:in std_logic_vector(31 downto 0);
			pc_write:in std_logic;
			pc_out:out std_logic_vector(31 downto 0));
end component;

-- InstMem
component InstMem is
	generic(g_CLKS_PER_BIT: integer);
	port(	clk, rst: in std_logic;
			Address: in std_logic_vector(31 downto 0);
			RX_in: in std_logic;
			endFlag: out std_logic;
			Instruction: out std_logic_vector(31 downto 0);
			startFlag: out std_logic;
			loadReset: out std_logic;
			loaded: out std_logic);
end component;

-- PCAdder
component pcadder is 
port(pc: in std_logic_vector(31 downto 0);
next_pc:out std_logic_vector(31 downto 0));
end component;

-- IF/ID
component IFID is port(	clk,
							rst: in std_logic;
							Flush: in std_logic;							
							endFlagIn: in std_logic;
							endFlagOut: out std_logic;
							Instruction_in,
							NewPC_in: in std_logic_vector(31 downto 0);
							Write_in: in std_logic;
							Instruction_out,
							NewPC_out: out std_logic_vector(31 downto 0));
end component;

-- OrWrite
component OrWrite	is port(In1, In2: in std_logic;
								output: out std_logic);
end component;

-- AndBranch
component AndBranch is port(Branch, Zero: in std_logic;
									Branch_out: out std_logic);
end component;

-- NotStall
component NotStall is port(Stall: in std_logic;
								Write_out: out std_logic);
end component;

-- HazardDetectionUnit
component HazardDetectionUnit is port(id_ex_mem_read: in std_logic;
												id_ex_rt,
												if_id_rs,
												if_id_rt: in std_logic_vector(4 downto 0);
												stall: out std_logic);
end component;


-- OrFlush
component OrFlush is port(Branch, Stall: in std_logic;
								Flush: out std_logic);
end component;

-- SignExtend
component signextend is
	port (
		sign_in   : in std_logic_vector(15 downto 0);
		sign_out  : out std_logic_vector(31 downto 0));
end component;

-- Registers
component RegBank is
	generic(g_CLKS_PER_BIT: integer);
	port(clk,
								rst: in std_logic;
								endFlag: in std_logic;
								ReadReg1,
								ReadReg2,
								WriteReg: in std_logic_vector(4 downto 0);
								WriteData: in std_logic_vector(31 downto 0);
								RegWrite: in std_logic;
								outRX: out std_logic;
								ReadData1,
								ReadData2: out std_logic_vector(31 downto 0));
end component;

-- MuxFwdA
component muxfwda is
	port(reg1,reg2,reg3:in std_logic_vector(31 downto 0);
			forwarda:in std_logic_vector(1 downto 0);
			reg_out:out std_logic_vector(31 downto 0));
end component;

-- MuxFwdB
component muxfwdb is
	port(reg1,reg2,reg3:in std_logic_vector(31 downto 0);
			forwardb:in std_logic_vector(1 downto 0);
			reg_out:out std_logic_vector(31 downto 0));
end component;

-- MuxReg
component muxreg is
	port(reg1,reg2:in std_logic_vector(31 downto 0);
			alusrc:in std_logic;
			alu_operand:out std_logic_vector(31 downto 0));
end component;

-- ALUControl
component alu_control is
	port(func:in std_logic_vector(5 downto 0);
			aluop:in std_logic_vector(1 downto 0);
			operation:out std_logic_vector(3 downto 0));
end component;

-- ALU
component alu is
	port(in1,in2:in std_logic_vector(31 downto 0);
			operation:in std_logic_vector(3 downto 0);
			result:out std_logic_vector(31 downto 0);
			zero:out std_logic);
end component;

-- ShiftImm
component shiftimm is
port (imm:in std_logic_vector(31 downto 0);
		branch_offset:out std_logic_vector(31 downto 0));
end component;


-- AddBranch
component AddBranch is port(In1, In2: in std_logic_vector(31 downto 0);
									output: out std_logic_vector(31 downto 0));
end component;

-- MuxDst
component muxdst is
	port(ins_rt,rd_field:in std_logic_vector(4 downto 0);
			regdst:in std_logic;
			des_reg:out std_logic_vector(4 downto 0));
end component;


-- ForwardingUnit
component ForwardingUnit is port(ex_mem_reg_write,
										mem_wb_reg_write: in std_logic;
										ex_mem_rd,
										mem_wb_rd: in std_logic_vector(4 downto 0);
										id_ex_rs,
										id_ex_rt: in std_logic_vector(4 downto 0);
										fwd_a,
										fwd_b: out std_logic_vector(1 downto 0));
end component;

-- DataMem
component DataMem is port(	clk,
								rst: in std_logic;
								Address: in std_logic_vector(31 downto 0);
								MemRead,
								MemWrite: in std_logic;
								WriteData: in std_logic_vector(31 downto 0);
								ReadData: out std_logic_vector(31 downto 0));
end component;

-- MuxMem
component muxmem is
	port(alu_data,mem_data:in std_logic_vector(31 downto 0);
			memtoreg:in std_logic;
			writedata:out std_logic_vector(31 downto 0));
end component;

-- Control
component Control is port(Opcode: in std_logic_vector(5 downto 0);
								ALUOp: out std_logic_vector(1 downto 0);
								ALUSrc, Branch, MemRead, MemToReg, MemWrite, RegDst, RegWrite: out std_logic);
end component;

-- ID/EX
component IDEX is port(clk, rst: in std_logic;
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
								
							
							
							
							
end component;


-- ExMem
component EXMEM is port(clk, rst: in std_logic;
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
end component;


-- Mem/WB
component MEMWB port(clk, rst: in std_logic;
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
end component;



begin




-- a new load resets everything but the loader, like KEY3
cpuRst <= rst and not loadReset;

muxpc1:muxpc port map(PC_4,ExMem_Target,branch,newPC);

programcounter1:programcounter port map(clk,cpuRst,startFlag,newPC,writePC,address);
InstMem1:InstMem generic map(g_CLKS_PER_BIT) port map(clk,rst,address,RX_in,instruction_endFlag,instruction_IFID_in,startFlag,loadReset,programLoaded);

LEDR <= (0 => programLoaded, 1 => startFlag, others => '0');



pcadder1:pcadder port map(address,PC_4);

IFID1:IFID port map(clk, cpuRst, branch, instruction_endFlag, IFID_endFlag, instruction_IFID_in,PC_4,writePC,instruction_IFID_out,IFID_NewPC_out);








OrWrite1:OrWrite port map(branch,sigNotStall,writePC);

AndBranch1:AndBranch port map(ExMem_Branch,ExMem_Zero,branch);

NotStall1:NotStall port map(stall,sigNotStall);

HazardDetectionUnit1:HazardDetectionUnit port map(IDEX_memRead,IDEX_Rt,instruction_IFID_out(25 downto 21),instruction_IFID_out(20 downto 16),stall);

OrFlush1:OrFlush port map(branch,stall,sigorFlush);

signextend1:signextend port map(instruction_IFID_out(15 downto 0),signEx);

RegBank1:RegBank generic map(g_CLKS_PER_BIT) port map(clk,cpuRst,IFID_endFlag,instruction_IFID_out(25 downto 21),instruction_IFID_out(20 downto 16),MEMWB_RegBankDst,sigmuxMem,MEMWB_RegWrite,TX_out,readData1,readData2);


muxfwda1:muxfwda port map(IDEX_ReadData1,sigmuxMem,ExMem_Result,FwdA,sigMuxFwdA);

muxfwdb1:muxfwdb port map(IDEX_ReadData2,sigmuxMem,ExMem_Result,FwdB,sigMuxFwdB);

muxreg1:muxreg port map(sigMuxFwdB,IDEX_Imm,IDEX_ALUSrc,sigMuxReg);

alu_control1:alu_control port map(IDEX_Imm(5 downto 0),IDEX_ALUOP,operation);

alu1:alu port map(sigMuxFwdA,sigMuxReg,operation,result,zero);

shiftimm1:shiftimm port map(IDEX_Imm,shiftLeft);

AddBranch1:AddBranch port map(IDEX_NewPC,shiftLeft,sigaddBranch);

muxdst1:muxdst port map(IDEX_Rt,IDEX_Rd,IDEX_RegDst,sigmuxDst);

ForwardingUnit1:ForwardingUnit port map(ExMem_RegWrite,MEMWB_RegWrite,ExMem_RegBankDst,MEMWB_RegBankDst,IDEX_Rs,IDEX_Rt,FwdA, FwdB);

DataMem1:DataMem port map(clk,cpuRst,ExMem_Result,ExMem_MemRead,ExMem_MemWrite,ExMem_ReadData2,readData);

muxmem1:muxmem port map(MEMWB_Result,MEMWB_ReadData,MEMWB_MemToReg,sigmuxMem);

Control1:Control port map(instruction_IFID_out(31 downto 26),control_ALUOP,control_ALUSrc, control_Branch, control_memRead, control_MemToReg, control_MemWrite, control_RegDst, control_RegWrite);

IDEX1:IDEX port map(clk,cpuRst,control_ALUOP,control_ALUSrc,control_Branch,sigorFlush,signEx,control_memRead, control_MemToReg, control_MemWrite,IFID_NewPC_out,instruction_IFID_out(15 downto 11),readData1, readData2,control_RegDst, control_RegWrite,instruction_IFID_out(25 downto 21),instruction_IFID_out(20 downto 16),IDEX_ALUOP, IDEX_ALUSrc,IDEX_Branch, IDEX_Imm,IDEX_memRead, IDEX_MemToReg, IDEX_MemWrite,IDEX_NewPC,IDEX_Rd,IDEX_ReadData1, IDEX_ReadData2, IDEX_RegDst,IDEX_RegWrite, IDEX_Rs,IDEX_Rt);

 
EXMEM1:EXMEM port map(clk,cpuRst,IDEX_Branch,branch,IDEX_memRead,IDEX_MemToReg, IDEX_MemWrite,sigMuxFwdB,sigmuxDst,IDEX_RegWrite,result,sigaddBranch,zero, ExMem_Branch, ExMem_MemRead, ExMem_MemToReg,ExMem_MemWrite, ExMem_ReadData2, ExMem_RegBankDst, ExMem_RegWrite, ExMem_Result, ExMem_Target, ExMem_Zero);

MEMWB1:MEMWB port map(clk,cpuRst, ExMem_MemToReg,readData, ExMem_RegBankDst, ExMem_RegWrite, ExMem_Result, MEMWB_MemToReg, MEMWB_ReadData, MEMWB_RegBankDst, MEMWB_RegWrite, MEMWB_Result);


end;