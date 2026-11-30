library ieee;
use ieee.std_logic_1164.all;


entity getRX32bits is
	generic(g_CLKS_PER_BIT: integer := 5208);
	port(	clk, rst: in std_logic;
			serial: in std_logic;
			endFlag: out std_logic;
			dataOut: out std_logic_vector(31 downto 0));
end;


architecture getRX32bits of getRX32bits is

component UART_RX is
  generic (
    g_CLKS_PER_BIT : integer := 5208     -- Needs to be set correctly
    );
  port (
    i_Clk       : in  std_logic;
    i_RX_Serial : in  std_logic;
    o_RX_DV     : out std_logic;
    o_RX_Byte   : out std_logic_vector(7 downto 0)
    );
end component;

type state is (byte1, byte2, byte3, byte4);
signal currentState: state := byte1;

signal byteRX: std_logic_vector(7 downto 0);
signal dataSignal: std_logic_vector(31 downto 0);
signal start: std_logic;
signal done: std_logic;

begin
	process(clk, rst)
	begin
		if(rst='0')
		then
			endFlag <= '0';
			start <= '0';
			dataSignal <= (others=>'0');
			currentState <= byte1;
		elsif(clk'event and clk='1')
		then
			case currentState is

				when byte1 =>
					endFlag <= '0';
					if(done='1')
					then
						currentState <= byte2;
						dataSignal(7 downto 0) <= byteRX;
						start <= '0';
					else
						currentState <= byte1;
					end if;
				
				when byte2 =>
					start <= '0';
					if(done='1' and start='1')
					then
						currentState <= byte3;
						dataSignal(15 downto 8) <= byteRX;
						
					else
						currentState <= byte2;
						if(done='0')	-- wait for the first byte to finish before reading the next one
						then
							start <= '1';
						end if;
					end if;
				
				when byte3 =>
					start <= '0';
					if(done='1' and start='1')
					then
						currentState <= byte4;
						dataSignal(23 downto 16) <= byteRX;
					else
						currentState <= byte3;
						if(done='0')	-- wait for the second byte to finish before reading the next one
						then
							start <= '1';
						end if;
					end if;
				
				when byte4 =>
					start <= '0';
					if(done='1' and start='1')
					then
						currentState <= byte1;

						dataSignal(31 downto 24) <= byteRX;
						endFlag <= '1';
					else
						currentState <= byte4;
						if(done='0')	-- wait for the third byte to finish before reading the next one
						then
							start <= '1';
						end if;
					end if;
					
			end case;
		end if;
	end process;
	
	UART_RX1: UART_RX generic map(g_CLKS_PER_BIT) port map(clk,serial,done,byteRX);
	
	dataOut <= dataSignal;
	
end;