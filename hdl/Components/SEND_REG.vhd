library ieee;
use ieee.std_logic_1164.all;

entity SEND_REG is
	generic(g_CLKS_PER_BIT: integer := 5208);
	port(clk: in std_logic;
									startFlag: in std_logic;
									dataIn: std_logic_vector(31 downto 0);
									activeOut: out std_logic;
									serial: out std_logic);
end;

architecture SEND_REG of SEND_REG is

component UART_TX is
  generic (
    g_CLKS_PER_BIT : integer := 5208     -- Needs to be set correctly
    );
  port (
    i_Clk       : in  std_logic;
    i_TX_DV     : in  std_logic;
    i_TX_Byte   : in  std_logic_vector(7 downto 0);
    o_TX_Active : out std_logic;
    o_TX_Serial : out std_logic;
    o_TX_Done   : out std_logic
    );
end component;

signal done, isActive, start: std_logic;
signal data: std_logic_vector(7 downto 0);

-- FSM
type state is (idle, send1, send2, send3, send4);
signal currentState: state := idle;

begin

process(clk, startFlag)
begin
	if(clk'event and clk='1')
	then
	
		case currentState is
		
			when idle => 
				activeOut <= '0';
				start <= '0';
				if(startFlag='1')	-- start sending
				then
					currentState <= send1;
					activeOut <= '1';
				else
					currentState <= idle;
				end if;
			
			when send1 =>
				start <= '0';
				if(done='0' and isActive='0' and start='0')	-- we also need to check "start" so prevent skipping
				then
					start <= '1';
					currentState <= send2;
					data <= dataIn(7 downto 0);	-- send byte
				else
					currentState <= send1;
				end if;

			when send2 => 
				start <= '0';
				if(done='0' and isActive='0' and start='0')
				then
					start <= '1';
					currentState <= send3;
					data <= dataIn(15 downto 8);	-- send byte
				else
					currentState <= send2;
				end if;
				
			when send3 => 
				start <= '0';
				if(done='0' and isActive='0' and start='0')
				then
					start <= '1';
					currentState <= send4;
					data <= dataIn(23 downto 16);	-- send byte
				else
					currentState <= send3;
				end if;
				
			when send4 =>
				start <= '0';
				if(done='0' and isActive='0' and start='0')
				then
					start <= '1';
					currentState <= idle;
					data <= dataIn(31 downto 24);	-- send byte
				else
					currentState <= send4;
				end if;
			
			when others =>
				currentState <= idle;
				
		end case;
	end if;
end process;
	TX1: UART_TX generic map (g_CLKS_PER_BIT) port map(clk,	start,	data,	isActive, serial, done);
end;