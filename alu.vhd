library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity alu is
    port (
        alu_op    : in  std_logic_vector(2 downto 0);
        op_a      : in  std_logic_vector(DATA_WIDTH - 1 downto 0); -- Viene de Rd
        op_b      : in  std_logic_vector(DATA_WIDTH - 1 downto 0); -- Viene de Rs o Inmediato
        alu_out   : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        zero_flag : out std_logic
    );
end entity alu;

architecture behavioral of alu is
    signal res_int : std_logic_vector(DATA_WIDTH - 1 downto 0);
begin

    process(alu_op, op_a, op_b)
    begin
        case alu_op is
            when ALU_PASS =>
                res_int <= op_a;
            when ALU_ADD =>
                res_int <= std_logic_vector(unsigned(op_a) + unsigned(op_b));
            when ALU_SUB =>
                res_int <= std_logic_vector(unsigned(op_a) - unsigned(op_b));
            when ALU_AND =>
                res_int <= op_a and op_b;
            when ALU_OR =>
                res_int <= op_a or op_b;
            when ALU_XOR =>
                res_int <= op_a xor op_b;
            when others =>
                res_int <= (others => '0');
        end case;
    end process;

    alu_out   <= res_int;
    zero_flag <= '1' when res_int = x"00" else '0';

end architecture behavioral;