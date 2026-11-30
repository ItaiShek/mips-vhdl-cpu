library ieee;
use ieee.std_logic_1164.all;

-- Holds all the MIPS registers and provides read/write to them.
-- The values of ReadReg1 and ReadReg2 are read to the outputs.
-- WriteData is written to the WriteReg at the clock transition if RegWrite is enabled.
-- When the same register is read from and written to in the same clock cycle, this register
-- bank also forwards the written value to the output.

-- https://web.cse.ohio-state.edu/~teodorescu.1/download/teaching/cse675.au08/Cse675.02.E.MemoryDesign_part1.pdf

entity RegBank is
	generic(g_CLKS_PER_BIT: integer := 5208);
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
end;

architecture RegBank of RegBank is

-- Registers:
signal	zero,
			at,
			v0,
			v1,
			a0,
			a1,
			a2,
			a3,
			t0,
			t1,
			t2,
			t3,
			t4,
			t5,
			t6,
			t7,
			s0,
			s1,
			s2,
			s3,
			s4,
			s5,
			s6,
			s7,
			t8,
			t9,
			k0,
			k1,
			gp,
			sp,
			fp,
			ra: 	std_logic_vector(31 downto 0):=(others=>'0');

signal counter: integer range 0 to 50 := 0;


component sendRegisters
	generic(g_CLKS_PER_BIT: integer);
	port(	clk: in std_logic;
										startFlag: in std_logic;
										reg1,reg2,reg3,reg4,reg5,reg6,reg7,reg8,reg9,reg10,reg11,reg12,reg13,reg14,reg15,reg16,reg17,reg18,reg19,reg20,reg21,reg22,reg23,reg24,reg25,reg26,reg27,reg28,reg29,reg30,reg31,reg32: in std_logic_vector(31 downto 0);
										serial: out std_logic);
end component;


signal startFlag: std_logic := '0';

-- FSM
type state is (idle, sendReg);
signal currentState: state := idle;

begin
	process(clk, rst)
	begin
		if(rst='0')
		then
			at <= (others=>'0');
			v0 <= (others=>'0');
			v1 <= (others=>'0');
			a0 <= (others=>'0');
			a1 <= (others=>'0');			
			a2 <= (others=>'0');
			a3 <= (others=>'0');
			t0 <= (others=>'0');
			t1 <= (others=>'0');
			t2 <= (others=>'0');
			t3 <= (others=>'0');
			t4 <= (others=>'0');
			t5 <= (others=>'0');
			t6 <= (others=>'0');
			t7 <= (others=>'0');
			s0 <= (others=>'0');
			s1 <= (others=>'0');
			s2 <= (others=>'0');
			s3 <= (others=>'0');
			s4 <= (others=>'0');
			s5 <= (others=>'0');
			s6 <= (others=>'0');
			s7 <= (others=>'0');
			t8 <= (others=>'0');
			t9 <= (others=>'0');
			k0 <= (others=>'0');
			k1 <= (others=>'0');
			gp <= (others=>'0');
			sp <= (others=>'0');
			fp <= (others=>'0');
			ra <= (others=>'0');
		elsif(clk'event and clk='1')
		then
			if(RegWrite='1')	-- write to registers
			then
				case WriteReg is	-- WriteReg = register address
					when "00000" => zero <= (others=>'0');
					when "00001" => at <= WriteData;
					when "00010" => v0 <= WriteData;
					when "00011" => v1 <= WriteData;
					when "00100" => a0 <= WriteData;
					when "00101" => a1 <= WriteData;
					when "00110" => a2 <= WriteData;
					when "00111" => a3 <= WriteData;
					when "01000" => t0 <= WriteData;
					when "01001" => t1 <= WriteData;
					when "01010" => t2 <= WriteData;
					when "01011" => t3 <= WriteData;
					when "01100" => t4 <= WriteData;
					when "01101" => t5 <= WriteData;
					when "01110" => t6 <= WriteData;
					when "01111" => t7 <= WriteData;
					when "10000" => s0 <= WriteData;
					when "10001" => s1 <= WriteData;
					when "10010" => s2 <= WriteData;
					when "10011" => s3 <= WriteData;
					when "10100" => s4 <= WriteData;
					when "10101" => s5 <= WriteData;
					when "10110" => s6 <= WriteData;
					when "10111" => s7 <= WriteData;
					when "11000" => t8 <= WriteData;
					when "11001" => t9 <= WriteData;
					when "11010" => k0 <= WriteData;
					when "11011" => k1 <= WriteData;
					when "11100" => gp <= WriteData;
					when "11101" => sp <= WriteData;
					when "11110" => fp <= WriteData;
					when "11111" => ra <= WriteData;
					when others => null;
				end case;
			
			end if;
		end if;
	end process;
	
	
FSM:	process(clk, rst)
		begin

			if(rst='0')
			then
				counter <= 0;
				startFlag <= '0';
				currentState <= idle;
			elsif(clk'event and clk='1')
			then
				case currentState is
					
					when idle =>
						counter <= 0;
						startFlag <= '0';
						if(endFlag='1')
						then
							currentState <= sendReg;							
						else
							currentState <= idle;
						end if;
						
					when sendReg =>
						-- wait 16 clocks so the last writes are done before sending the registers
						counter <= counter + 1;
						if(counter = 15)
						then
							startFlag <= '1';
							currentState <= idle;
						else
							currentState <= sendReg;
						end if;
				
				end case;
				
			end if;
		end process;
	
	-- send the registers to the PC through UART
	sendRegisters1: sendRegisters generic map(g_CLKS_PER_BIT) port map(clk, startFlag, zero,at,v0,v1,a0,a1,a2,a3,t0,t1,t2,t3,t4,t5,t6,t7,s0,s1,s2,s3,s4,s5,s6,s7,t8,t9,k0,k1,gp,sp,fp,ra,outRX);
	
	-- output data asynchronously:
	
	-- read data from register
	ReadData1		<=		WriteData	when RegWrite = '1' and WriteReg = ReadReg1 and WriteReg /= "00000"	else	--	read and write in the same cycle - forward to output
								x"00000000"	when RegWrite = '1' and WriteReg = ReadReg1 and WriteReg = "00000"	else	--	read and write in the same cycle - forward to output
								zero			when ReadReg1 = "00000"	else
								at				when ReadReg1 = "00001"	else
								v0				when ReadReg1 = "00010"	else
								v1				when ReadReg1 = "00011"	else
								a0				when ReadReg1 = "00100"	else
								a1				when ReadReg1 = "00101"	else
								a2				when ReadReg1 = "00110"	else
								a3				when ReadReg1 = "00111"	else
								t0				when ReadReg1 = "01000"	else
								t1				when ReadReg1 = "01001"	else
								t2				when ReadReg1 = "01010"	else
								t3				when ReadReg1 = "01011"	else
								t4				when ReadReg1 = "01100"	else
								t5				when ReadReg1 = "01101"	else
								t6				when ReadReg1 = "01110"	else
								t7				when ReadReg1 = "01111"	else
								s0				when ReadReg1 = "10000"	else
								s1				when ReadReg1 = "10001"	else
								s2				when ReadReg1 = "10010"	else
								s3				when ReadReg1 = "10011"	else
								s4				when ReadReg1 = "10100"	else
								s5				when ReadReg1 = "10101"	else
								s6				when ReadReg1 = "10110"	else
								s7				when ReadReg1 = "10111"	else
								t8				when ReadReg1 = "11000"	else
								t9				when ReadReg1 = "11001"	else
								k0				when ReadReg1 = "11010"	else
								k1				when ReadReg1 = "11011"	else
								gp				when ReadReg1 = "11100"	else
								sp				when ReadReg1 = "11101"	else
								fp				when ReadReg1 = "11110"	else
								ra				when ReadReg1 = "11111"	else
								x"00000000";
	
	-- read data from register
	ReadData2		<=		WriteData	when RegWrite = '1' and WriteReg = ReadReg2 and WriteReg /= "00000" else	--	read and write in the same cycle - forward to output
								x"00000000"	when RegWrite = '1' and WriteReg = ReadReg2 and WriteReg = "00000"	else	--	read and write in the same cycle - forward to output
								zero			when ReadReg2 = "00000"	else
								at				when ReadReg2 = "00001"	else
								v0				when ReadReg2 = "00010"	else
								v1				when ReadReg2 = "00011"	else
								a0				when ReadReg2 = "00100"	else
								a1				when ReadReg2 = "00101"	else
								a2				when ReadReg2 = "00110"	else
								a3				when ReadReg2 = "00111"	else
								t0				when ReadReg2 = "01000"	else
								t1				when ReadReg2 = "01001"	else
								t2				when ReadReg2 = "01010"	else
								t3				when ReadReg2 = "01011"	else
								t4				when ReadReg2 = "01100"	else
								t5				when ReadReg2 = "01101"	else
								t6				when ReadReg2 = "01110"	else
								t7				when ReadReg2 = "01111"	else
								s0				when ReadReg2 = "10000"	else
								s1				when ReadReg2 = "10001"	else
								s2				when ReadReg2 = "10010"	else
								s3				when ReadReg2 = "10011"	else
								s4				when ReadReg2 = "10100"	else
								s5				when ReadReg2 = "10101"	else
								s6				when ReadReg2 = "10110"	else
								s7				when ReadReg2 = "10111"	else
								t8				when ReadReg2 = "11000"	else
								t9				when ReadReg2 = "11001"	else
								k0				when ReadReg2 = "11010"	else
								k1				when ReadReg2 = "11011"	else
								gp				when ReadReg2 = "11100"	else
								sp				when ReadReg2 = "11101"	else
								fp				when ReadReg2 = "11110"	else
								ra				when ReadReg2 = "11111"	else
								x"00000000";

end;