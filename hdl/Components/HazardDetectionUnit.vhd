library ieee;
use ieee.std_logic_1164.all;


-- The hazard detection unit detects when a stall should occur
-- There's a stall when a value of a register in the Ex stage is
-- loaded from memory in the Mem stage by the previous instruction

-- id_ex_mem_read:	identifier of the ID/EX.MemRead input.
-- id_ex_rt:			identifier of the ID/EX.Rt input.
-- if_id_rs:			identifier of the IF/ID.Rs input.
-- if_id_rt:			identifier of the IF/ID.Rt input.
-- stall:				identifier of the output

entity HazardDetectionUnit is port(id_ex_mem_read: in std_logic;
												id_ex_rt,
												if_id_rs,
												if_id_rt: in std_logic_vector(4 downto 0);
												stall: out std_logic);
end;


architecture HazardDetectionUnit of HazardDetectionUnit is
begin
	stall <= '1' when (id_ex_mem_read/='0' and (id_ex_rt=if_id_rs or id_ex_rt=if_id_rt)) else
				'0';
end;