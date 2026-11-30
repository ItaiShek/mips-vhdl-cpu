library ieee;
use ieee.std_logic_1164.all;

-- TOP LEVEL ENTITY

entity MIPS is port(	CLOCK_50:	in std_logic;
							KEY: in std_logic_vector(3 downto 0);
							LEDR: out std_logic_vector(17 downto 0);
							
							GPIO: inout std_logic_vector(35 downto 0));
end;

architecture MIPS of MIPS is

component MIPS_LOGIC is port(	clk, rst: in std_logic;
										RX_in: in std_logic;
										TX_out: out std_logic;
										LEDR: out std_logic_vector(17 downto 0));
end component;

begin
	MIPS_CPU: MIPS_LOGIC port map(CLOCK_50, KEY(3), GPIO(0), GPIO(1), LEDR);
end;