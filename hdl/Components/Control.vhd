library ieee;
use ieee.std_logic_1164.all;

-- RegDst	-	which field for write register
-- RegWrite -	write to register file
-- ALUSrc	-	source for second ALU input
-- Branch	-	branch instruction, AndBranch combines it with Zero to select the PC source
-- MemRead	-	read input address from memory
-- MemWrite	-	write input address/data to memory
-- MemToReg	-	source of write register port data input

-- Table from: https://itectec.com/electrical/electronic-mips-main-control-logic
-- 
-- 			|	R-format	|	lw	|	sw	|	beq
-- ________________________________________
-- RegDst	|		1		|	0	|	X	|	X	
-- ALUSrc	|		0		|	1	|	1	|	0	
-- MemToReg	|		0		|	1	|	X	|	X	
-- RegWrite	|		1		|	1	|	0	|	0	
-- MemRead	|		0		|	1	|	0	|	0	
-- MemWrite	|		0		|	0	|	1	|	0	
-- Branch	|		0		|	0	|	0	|	1	
-- ALUOp		|		10		|	00	|	00	|	01	

-- http://mipsconverter.com/opcodes.html
-- 001111:	LUI
-- 001000:	ADDI
-- 000101:	BNE
-- 100101:	LHU
-- 001110:	XORI
-- 101011:	SW
-- 100000:	LB
-- 101000:	SB
-- 001101:	ORI
-- 000111:	BGTZ
-- 001100:	ANDI
-- 000000:	ADD, ADDU, AND, NOR, OR, SLT, SLTU, SUB, SUBU, XOR, SLL, SLLV, SRA, SRAV, SRL, SRLV, DIV, DIVU, MFHI, MFLO, MTHI, MTLO, MULT, MULTU, BREAK, JALR, JR, SYSCALL
-- 001010:	SLTI
-- 000100:	BEQ
-- 001001:	ADDIU
-- 100001:	LH
-- 000110:	BLEZ
-- 100100:	LBU
-- 101001:	SH
-- 000011:	JAL
-- 010000:	MFC0, MTC0
-- 001011:	SLTIU
-- 000001:	BGEZ, BGEZAL, BLTZ, BLTZAL
-- 100011:	LW
-- 000010:	J

entity Control is port(Opcode: in std_logic_vector(5 downto 0);
								ALUOp: out std_logic_vector(1 downto 0);
								ALUSrc, Branch, MemRead, MemToReg, MemWrite, RegDst, RegWrite: out std_logic);
end;

architecture Control of Control is
signal temp: std_logic_vector(8 downto 0);
begin
	with Opcode select temp <= "110000010" when "000000",	-- R-format
										"000100010" when "001000",	-- addi
										"001010000" when "000100",	-- beq
										"000101011" when "100011",	-- lw
										"000100100" when "101011",	-- sw
										(others=>'0') when others;	-- unsupported opcodes behave as NOP

	(RegDst, ALUOp(1), ALUOp(0), AluSrc, Branch, MemRead, MemWrite, RegWrite, MemToReg) <= temp;
	
end;