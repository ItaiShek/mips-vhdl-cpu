library ieee;
use ieee.std_logic_1164.all;

-- ex_mem_reg_write: identifier of the EX/MEM.RegWrite input.
-- mem_wb_reg_write: identifier of the MEM/WB.RegWrite input.
-- ex_mem_rd:			identifier of the EX/MEM.Rd input.
-- mem_wb_rd:			identifier of the MEM/WB.Rd input.
-- id_ex_rs:			identifier of the ID/EX.Rs input.
-- id_ex_rt:			identifier of the ID/EX.Rt input.
-- fwd_a:				identifier of the ForwardA output.
-- fwd_b:				identifier of the ForwardB output.

entity ForwardingUnit is port(ex_mem_reg_write,
										mem_wb_reg_write: in std_logic;
										ex_mem_rd,
										mem_wb_rd: in std_logic_vector(4 downto 0);
										id_ex_rs,
										id_ex_rt: in std_logic_vector(4 downto 0);
										fwd_a,
										fwd_b: out std_logic_vector(1 downto 0));
end;

architecture ForwardingUnit of ForwardingUnit is
begin

	fwd_a <=	"10" when ((ex_mem_reg_write = '1') and (ex_mem_rd /= "00000") and (ex_mem_rd = id_ex_rs)) else
				"01" when ((mem_wb_reg_write = '1') and (mem_wb_rd /= "00000") and (mem_wb_rd = id_ex_rs)) else
				"00";
	
	fwd_b <=	"10" when ((ex_mem_reg_write = '1') and (ex_mem_rd /= "00000") and (ex_mem_rd = id_ex_rt)) else
				"01" when ((mem_wb_reg_write = '1') and (mem_wb_rd /= "00000") and (mem_wb_rd = id_ex_rt)) else
				"00";

end;