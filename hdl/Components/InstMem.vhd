library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Contains the program being executed

entity InstMem is
	generic(g_CLKS_PER_BIT: integer := 5208);
	port(	clk, rst: in std_logic;
			Address: in std_logic_vector(31 downto 0);	-- from PC
			RX_in: in std_logic;
			endFlag: out std_logic;
			Instruction: out std_logic_vector(31 downto 0);
			startFlag: out std_logic;
			loadReset: out std_logic;	-- one clock pulse when a new program starts loading
			loaded: out std_logic);		-- a whole program is in memory
end;



architecture InstMem of InstMem is


component getRX32bits is
	generic(g_CLKS_PER_BIT: integer);
	port(	clk, rst: in std_logic;
			serial: in std_logic;
			endFlag: out std_logic;
			dataOut: out std_logic_vector(31 downto 0));
end component;

signal dataOutRX: std_logic_vector(31 downto 0);	-- instruction from UART
signal done: std_logic;	-- flag when a single instruction is read from UART

-- RAM and address
type RAM_64x32 is array(0 to 63) of std_logic_vector(31 downto 0);	-- RAM size = 64*32bits = 64*4bytes = 256bytes
signal DM: RAM_64x32:=(others=>(others=>'0'));

signal currentAddress: integer range 0 to 64 := 0;
signal startFlagBuf: std_logic := '0';	-- when high start the processor
signal currentInst: std_logic_vector(31 downto 0);	-- the instruction from the RAM

-- FSM
type state is (idle, readUART);
signal curentState: state := idle;

begin

	process(clk, rst)
	begin
		if(rst='0')
		then
			DM <= (others=>(others=>'0'));
			currentAddress <= 0;
			startFlagBuf <= '0';
			loadReset <= '0';
			loaded <= '0';
			curentState <= idle;
		elsif(clk'event and clk='1')
		then
			loadReset <= '0';

			case curentState is

				when idle =>

					if(currentInst=x"FFFFFFFF")
					then
						startFlagBuf<= '0';
					end if;

					-- first word of a new program: clear everything like KEY3 does, also stops a running program
					if(done='1')
					then
						DM <= (others=>(others=>'0'));
						DM(0) <= dataOutRX;
						currentAddress <= 1;
						startFlagBuf <= '0';
						loadReset <= '1';
						loaded <= '0';
						curentState <= readUART;

						if(dataOutRX=x"FFFFFFFF")
						then
							currentAddress <= 0;
							curentState <= idle;
							startFlagBuf <= '1';
							loaded <= '1';
						end if;
					end if;

				when readUART =>

					curentState <= readUART;
					if(done='1')
					then
						-- the assembler never sends more than 64 words, ignore anything past that
						if(currentAddress < 64)
						then
							DM(currentAddress) <= dataOutRX;
							currentAddress <= currentAddress + 1;
						end if;

						if(dataOutRX=x"FFFFFFFF")
						then
							currentAddress <= 0;
							curentState <= idle;
							startFlagBuf<= '1';	-- tell the processor to execute the instructions
							loaded <= '1';
						end if;

					end if;

			end case;

		end if;
	end process;

	getRX32bits1: getRX32bits generic map(g_CLKS_PER_BIT) port map(clk, rst, RX_in, done, dataOutRX);

	startFlag <= startFlagBuf;

	-- read from RAM, the index wraps instead of leaving the 64 words
	currentInst <= DM(to_integer(unsigned(Address(7 downto 2)))) when (startFlagBuf='1') else
						x"00000000";

	instruction <=	x"00000000" when currentInst=x"FFFFFFFF" else
						currentInst;

	endFlag <=	'1' when currentInst=x"FFFFFFFF" else
					'0';

end;
