library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity control_unit is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        opcode    : in  std_logic_vector(3 downto 0);
        zero_flag : in  std_logic;
        -- Senales de control hacia el Datapath y memorias
        pc_inc    : out std_logic;
        pc_load   : out std_logic;
        ir_load   : out std_logic;
        reg_write : out std_logic;
        reg_src   : out std_logic_vector(1 downto 0); -- 00: ALU, 01: RAM/IO, 10: Inmediato
        alu_op    : out std_logic_vector(2 downto 0);
        mem_write : out std_logic;
        -- Estado actual para mostrar en display 7 segmentos
        state_dbg : out std_logic_vector(3 downto 0)
    );
end entity control_unit;

architecture behavioral of control_unit is
    signal state, next_state : state_type := S_FETCH;
    signal z_reg             : std_logic  := '0';
    signal z_write           : std_logic  := '0';
begin

    -- Registro de estado y bandera Zero
    process(clk, rst)
    begin
        if rst = '1' then
            state <= S_FETCH;
            z_reg <= '0';
        elsif rising_edge(clk) then
            state <= next_state;
            if z_write = '1' then
                z_reg <= zero_flag;
            end if;
        end if;
    end process;

    -- Logica de transicion y salidas de control
    process(state, opcode, z_reg)
    begin
        -- Valores por defecto
        pc_inc    <= '0';
        pc_load   <= '0';
        ir_load   <= '0';
        reg_write <= '0';
        reg_src   <= "00";
        alu_op    <= ALU_PASS;
        mem_write <= '0';
        z_write   <= '0';
        state_dbg <= x"0";

        case state is
            when S_FETCH =>
                state_dbg  <= x"0";
                ir_load    <= '1';
                pc_inc     <= '1';
                next_state <= S_DECODE;

            when S_DECODE =>
                state_dbg  <= x"1";
                next_state <= S_EXECUTE;

            when S_EXECUTE =>
                state_dbg  <= x"2";
                next_state <= S_FETCH;

                case opcode is
                    when OP_NOP =>
                        null;

                    when OP_LDI =>
                        reg_src   <= "10";
                        reg_write <= '1';

                    when OP_LOAD =>
                        reg_src   <= "01";
                        reg_write <= '1';

                    when OP_STORE =>
                        mem_write <= '1';

                    when OP_ADD =>
                        alu_op    <= ALU_ADD;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_SUB =>
                        alu_op    <= ALU_SUB;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_AND =>
                        alu_op    <= ALU_AND;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_OR =>
                        alu_op    <= ALU_OR;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_XOR =>
                        alu_op    <= ALU_XOR;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_JMP =>
                        pc_load <= '1';

                    when OP_JZ =>
                        if z_reg = '1' then
                            pc_load <= '1';
                        end if;

                    when others =>
                        null;
                end case;
        end case;
    end process;

end architecture behavioral;