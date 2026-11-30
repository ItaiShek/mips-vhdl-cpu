library ieee;
use ieee.std_logic_1164.all;

entity sendRegisters is
	generic(g_CLKS_PER_BIT: integer := 5208);
	port(	clk: in std_logic;
										startFlag: in std_logic;
										reg1,reg2,reg3,reg4,reg5,reg6,reg7,reg8,reg9,reg10,reg11,reg12,reg13,reg14,reg15,reg16,reg17,reg18,reg19,reg20,reg21,reg22,reg23,reg24,reg25,reg26,reg27,reg28,reg29,reg30,reg31,reg32: in std_logic_vector(31 downto 0);
										serial: out std_logic);
end;

architecture sendRegisters of sendRegisters is

component SEND_REG
	generic(g_CLKS_PER_BIT: integer);
	port(clk: in std_logic;
								startFlag: in std_logic;
								dataIn: std_logic_vector(31 downto 0);
								activeOut: out std_logic;
								serial: out std_logic);
end component;

signal dataToSend: std_logic_vector(31 downto 0);
signal isActive: std_logic;
signal startSending: std_logic;

-- FSM
type state is (idle, send1, send2, send3, send4, send5, send6, send7, send8, send9, send10, send11, send12, send13, send14, send15, send16, send17, send18, send19, send20, send21, send22, send23, send24, send25, send26, send27, send28, send29, send30, send31,send32);
signal currentState: state := idle;

begin

process(clk)
begin
	if(clk'event and clk='1')
	then
		case currentState is
		
			when idle =>
				startSending <= '0';
				if(startFlag='1')
				then
					currentState <= send1;
				else
					currentState <= idle;
				end if;
			
			when send1 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
				 currentState <= send2;
				 dataToSend <= reg1;
				 startSending <= '1';
				else
				 currentState <= send1;
				end if;
								  
         when send2 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
					currentState <= send3;					
					dataToSend <= reg2;
					startSending <= '1';
				else
					currentState <= send2;
				end if;
			  
			when send3 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
				currentState <= send4;
						 dataToSend <= reg3;
						 startSending <= '1';
				else
						 currentState <= send3;
				end if;
					  
         when send4 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send5;
						 dataToSend <= reg4;
						 startSending <= '1';
				else
						 currentState <= send4;
				end if;
			  
         when send5 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send6;
						 dataToSend <= reg5;
						 startSending <= '1';
				else
						 currentState <= send5;
				end if;
			  
         when send6 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send7;
						 dataToSend <= reg6;
						 startSending <= '1';
				else
						 currentState <= send6;
				end if;

         when send7 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send8;
						 dataToSend <= reg7;
						 startSending <= '1';
				else
						 currentState <= send7;
				end if;
			  
         when send8 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send9;
						 dataToSend <= reg8;
						 startSending <= '1';
				else
						 currentState <= send8;
				end if;
		  
         when send9 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send10;
						 dataToSend <= reg9;
						 startSending <= '1';
				else
						 currentState <= send9;
				end if;
					  
         when send10 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send11;
						 dataToSend <= reg10;
						 startSending <= '1';
				else
						 currentState <= send10;
				end if;
			  
         when send11 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send12;
						 dataToSend <= reg11;
						 startSending <= '1';
				else
						 currentState <= send11;
				end if;
			  
         when send12 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send13;
						 dataToSend <= reg12;
						 startSending <= '1';
				else
						 currentState <= send12;
				end if;
		  
         when send13 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send14;
						 dataToSend <= reg13;
						 startSending <= '1';
				else
						 currentState <= send13;
				end if;
		  
         when send14 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send15;
						 dataToSend <= reg14;
						 startSending <= '1';
				else
						 currentState <= send14;
				end if;
			  
         when send15 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send16;
						 dataToSend <= reg15;
						 startSending <= '1';
				else
						 currentState <= send15;
				end if;
			  
         when send16 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send17;
						 dataToSend <= reg16;
						 startSending <= '1';
				else
						 currentState <= send16;
				end if;
			  
         when send17 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send18;
						 dataToSend <= reg17;
						 startSending <= '1';
				else
						 currentState <= send17;
				end if;
			  
         when send18 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send19;
						 dataToSend <= reg18;
						 startSending <= '1';
				else
						 currentState <= send18;
				end if;
			  
         when send19 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send20;
						 dataToSend <= reg19;
						 startSending <= '1';
				else
						 currentState <= send19;
				end if;
			  
         when send20 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send21;
						 dataToSend <= reg20;
						 startSending <= '1';
				else
						 currentState <= send20;
				end if;
					  
         when send21 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send22;
						 dataToSend <= reg21;
						 startSending <= '1';
				else
						 currentState <= send21;
				end if;
			  
         when send22 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send23;
						 dataToSend <= reg22;
						 startSending <= '1';
				else
						 currentState <= send22;
				end if;
		  
         when send23 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send24;
						 dataToSend <= reg23;
						 startSending <= '1';
				else
						 currentState <= send23;
				end if;
			  
         when send24 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send25;
						 dataToSend <= reg24;
						 startSending <= '1';
				else
						 currentState <= send24;
				end if;
			  
         when send25 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send26;
						 dataToSend <= reg25;
						 startSending <= '1';
				else
						 currentState <= send25;
				end if;
			  
         when send26 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send27;
						 dataToSend <= reg26;
						 startSending <= '1';
				else
						 currentState <= send26;
				end if;
			  
         when send27 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send28;
						 dataToSend <= reg27;
						 startSending <= '1';
				else
						 currentState <= send27;
				end if;
			  
         when send28 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send29;
						 dataToSend <= reg28;
						 startSending <= '1';
				else
						 currentState <= send28;
				end if;
			  
         when send29 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send30;
						 dataToSend <= reg29;
						 startSending <= '1';
				else
						 currentState <= send29;
				end if;
			  
         when send30 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send31;
						 dataToSend <= reg30;
						 startSending <= '1';
				else
						 currentState <= send30;
				end if;
			  
         when send31 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= send32;
						 dataToSend <= reg31;
						 startSending <= '1';
				else
						 currentState <= send31;
				end if;
			  
         when send32 =>
				startSending <= '0';
				if(isActive='0' and startSending='0')
				then
						 currentState <= idle;
						 dataToSend <= reg32;
						 startSending <= '1';
				else
						 currentState <= send32;
				end if;
				
			when others =>
				currentState <= idle;
				
		end case;
	end if;
end process;

	SEND_REG1: SEND_REG generic map(g_CLKS_PER_BIT) port map(clk, startSending, dataToSend, isActive, serial);
end;