library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity alu is
    port (
        alu_op    : in  std_logic_vector(2 downto 0);              -- Selector de operacion (ver cpu_pkg)
        op_a      : in  std_logic_vector(DATA_WIDTH - 1 downto 0); -- Operando A (viene de Rd)
        op_b      : in  std_logic_vector(DATA_WIDTH - 1 downto 0); -- Operando B (viene de Rs o Inmediato)
        alu_out   : out std_logic_vector(DATA_WIDTH - 1 downto 0); -- Resultado de la operacion
        zero_flag : out std_logic                                  -- '1' cuando alu_out es 0x00
    );
end entity alu;

architecture behavioral of alu is
    -- Senal interna para evaluar el resultado antes de asignarlo a la salida y a zero_flag
    signal res_int : std_logic_vector(DATA_WIDTH - 1 downto 0);
begin

    -- Logica combinacional principal de la ALU
    process(alu_op, op_a, op_b)
    begin
        case alu_op is
            when ALU_PASS =>
                -- Deja pasar el operando A sin modificarlo
                res_int <= op_a;
            when ALU_ADD =>
                -- Suma sin signo de 8 bits
                res_int <= std_logic_vector(unsigned(op_a) + unsigned(op_b));
            when ALU_SUB =>
                -- Resta sin signo de 8 bits (op_a - op_b)
                res_int <= std_logic_vector(unsigned(op_a) - unsigned(op_b));
            when ALU_AND =>
                -- Operacion logica AND bit a bit
                res_int <= op_a and op_b;
            when ALU_OR =>
                -- Operacion logica OR bit a bit
                res_int <= op_a or op_b;
            when ALU_XOR =>
                -- Operacion logica XOR bit a bit
                res_int <= op_a xor op_b;
            when others =>
                -- Caso por defecto para codigos no definidos
                res_int <= (others => '0');
        end case;
    end process;

    -- Asignacion del resultado final y calculo combinacional de la bandera Zero
    alu_out   <= res_int;
    zero_flag <= '1' when res_int = x"00" else '0';

end architecture behavioral;