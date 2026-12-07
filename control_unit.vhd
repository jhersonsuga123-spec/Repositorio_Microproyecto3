library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity control_unit is
    port (
        clk       : in  std_logic;                    -- Reloj del sistema
        rst       : in  std_logic;                    -- Reset asincrono activo en alto
        opcode    : in  std_logic_vector(3 downto 0); -- Codigo de operacion desde el IR
        zero_flag : in  std_logic;                    -- Bandera Zero proveniente de la ALU
        -- Senales de control hacia el Datapath y memorias
        pc_inc    : out std_logic;                    -- Incrementa el PC en 1
        pc_load   : out std_logic;                    -- Carga direccion de salto en el PC
        ir_load   : out std_logic;                    -- Captura la instruccion en el IR
        reg_write : out std_logic;                    -- Habilita escritura en el banco de registros
        reg_src   : out std_logic_vector(1 downto 0); -- Fuente de escritura: 00: ALU, 01: RAM/IO, 10: Inmediato
        alu_op    : out std_logic_vector(2 downto 0); -- Operacion seleccionada para la ALU
        mem_write : out std_logic;                    -- Habilita escritura en RAM/salidas
        -- Estado actual para mostrar en display 7 segmentos (0: FETCH, 1: DECODE, 2: EXECUTE)
        state_dbg : out std_logic_vector(3 downto 0)
    );
end entity control_unit;

architecture behavioral of control_unit is
    signal state, next_state : state_type := S_FETCH; -- Estado actual y siguiente de la FSM
    signal z_reg             : std_logic  := '0';     -- Bandera Zero almacenada de la ultima op ALU
    signal z_write           : std_logic  := '0';     -- Habilita la actualizacion de z_reg
begin

    -- Proceso secuencial: actualiza el estado de la FSM y guarda la bandera Zero
    -- solo cuando se ejecuta una instruccion aritmetico-logica (z_write = '1')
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

    -- Proceso combinacional: logica de transicion de estados y generacion de senales de control
    process(state, opcode, z_reg)
    begin
        -- Valores por defecto para evitar latches y mantener inactivas las senales no usadas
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
            -- Etapa 1 (FETCH): captura la instruccion actual de la ROM y avanza el PC
            when S_FETCH =>
                state_dbg  <= x"0";
                ir_load    <= '1';
                pc_inc     <= '1';
                next_state <= S_DECODE;

            -- Etapa 2 (DECODE): ciclo de preparacion/estabilizacion de operandos y opcode
            when S_DECODE =>
                state_dbg  <= x"1";
                next_state <= S_EXECUTE;

            -- Etapa 3 (EXECUTE): ejecuta la instruccion segun el opcode y vuelve a FETCH
            when S_EXECUTE =>
                state_dbg  <= x"2";
                next_state <= S_FETCH;

                case opcode is
                    when OP_NOP =>
                        -- No realiza ninguna accion
                        null;

                    when OP_LDI =>
                        -- Carga valor inmediato directamente en Rd
                        reg_src   <= "10";
                        reg_write <= '1';

                    when OP_LOAD =>
                        -- Lee desde RAM o switches mapeados hacia Rd
                        reg_src   <= "01";
                        reg_write <= '1';

                    when OP_STORE =>
                        -- Escribe el contenido de Rd en RAM o actuadores
                        mem_write <= '1';

                    when OP_ADD =>
                        -- Suma Rd + Rs, guarda en Rd y actualiza bandera Zero
                        alu_op    <= ALU_ADD;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_SUB =>
                        -- Resta Rd - Rs, guarda en Rd y actualiza bandera Zero
                        alu_op    <= ALU_SUB;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_AND =>
                        -- AND entre Rd y Rs, guarda en Rd y actualiza bandera Zero
                        alu_op    <= ALU_AND;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_OR =>
                        -- OR entre Rd y Rs, guarda en Rd y actualiza bandera Zero
                        alu_op    <= ALU_OR;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_XOR =>
                        -- XOR entre Rd y Rs, guarda en Rd y actualiza bandera Zero
                        alu_op    <= ALU_XOR;
                        reg_src   <= "00";
                        reg_write <= '1';
                        z_write   <= '1';

                    when OP_JMP =>
                        -- Salto incondicional: carga la direccion destino en el PC
                        pc_load <= '1';

                    when OP_JZ =>
                        -- Salto condicional: solo salta si la bandera Zero guardada esta en '1'
                        if z_reg = '1' then
                            pc_load <= '1';
                        end if;

                    when others =>
                        -- Opcodes no contemplados se tratan como NOP
                        null;
                end case;
        end case;
    end process;

end architecture behavioral;