-- Modulo superior del procesador RISC de 8 bits (arquitectura Harvard)
-- Une todos los bloques internos de la CPU y saca las salidas directo hacia GPIO_1 de la DE0
-- Se quitaron los displays y LEDs internos para que toda la demostracion salga hacia la maqueta

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity top_level is
    generic (
        -- Divide los 50 MHz de la tarjeta a ~25 Hz para poder ver el ciclo automatico a simple vista
        -- Si se baja a 300000 (~83 Hz) el modo manual responde mas rapido; en 0 corre directo para simular
        CLK_DIV_MAX : integer := 1000000
    );
    port (
        clk       : in  std_logic; -- Reloj principal de 50 MHz de la DE0 (PIN_G21)
        rst       : in  std_logic; -- Reset general del sistema con SW3 (PIN_G4, activo en 1)

        -- Entradas fisicas desde los switches de la placa
        sw_light  : in  std_logic; -- SW0 (PIN_J6): controla la luz en modo manual
        sw_fan    : in  std_logic; -- SW1 (PIN_H5): controla el ventilador en modo manual
        sw_mode   : in  std_logic; -- SW2 (PIN_H6): en 0 trabaja manual, en 1 pasa a automatico

        -- Salidas fisicas hacia la protoboard por el conector GPIO_1
        out_light : out std_logic; -- PIN_AA20 (Pin 2 GPIO_1): va a la resistencia limitadora y LEDs blancos
        out_fan   : out std_logic  -- PIN_AB20 (Pin 4 GPIO_1): va a la resistencia de 1k de la base del 2N2222A
    );
end entity top_level;

architecture structural of top_level is

    -- Reloj ya reducido que sincroniza todos los modulos internos de la CPU
    signal cpu_clk : std_logic := '0';

    -- Senales para recorrer la memoria de programa y partir la instruccion actual
    signal pc_out   : std_logic_vector(ADDR_WIDTH - 1 downto 0); -- Direccion actual que pide el PC
    signal rom_inst : std_logic_vector(INST_WIDTH - 1 downto 0); -- Palabra completa que entrega la ROM
    signal opcode   : std_logic_vector(3 downto 0);              -- Codigo de operacion (4 bits)
    signal rd_addr  : reg_addr_t;                                -- Direccion del registro destino (R0..R3)
    signal rs_addr  : reg_addr_t;                                -- Direccion del registro fuente (R0..R3)
    signal imm_addr : std_logic_vector(DATA_WIDTH - 1 downto 0); -- Dato inmediato o direccion de RAM/IO

    -- Buses de datos de 8 bits que comunican el mux, los registros, la ALU y la memoria
    signal reg_data_in  : std_logic_vector(DATA_WIDTH - 1 downto 0); -- Dato elegido para escribir en registros
    signal rd_data      : std_logic_vector(DATA_WIDTH - 1 downto 0); -- Valor almacenado en Rd
    signal rs_data      : std_logic_vector(DATA_WIDTH - 1 downto 0); -- Valor almacenado en Rs
    signal alu_out      : std_logic_vector(DATA_WIDTH - 1 downto 0); -- Resultado que entrega la ALU
    signal mem_data_out : std_logic_vector(DATA_WIDTH - 1 downto 0); -- Dato leido desde RAM o desde los switches

    -- Senales de control que activa paso a paso la maquina de estados (FSM)
    signal pc_inc    : std_logic;                    -- Avanza el PC a la siguiente instruccion (PC + 1)
    signal pc_load   : std_logic;                    -- Carga una direccion de salto en el PC
    signal ir_load   : std_logic;                    -- Guarda la instruccion nueva en el IR
    signal reg_write : std_logic;                    -- Habilita guardar un dato en el banco de registros
    signal reg_src   : std_logic_vector(1 downto 0); -- Selecciona fuente: 00=ALU, 01=Mem/IO, 10=Inmediato
    signal alu_op    : std_logic_vector(2 downto 0); -- Define que operacion ejecuta la ALU
    signal mem_write : std_logic;                    -- Habilita escribir en RAM o en puertos de salida
    signal zero_flag : std_logic;                    -- Vale '1' cuando alu_out = 0 (sirve para saltos condicionales)
    signal state_dbg : std_logic_vector(3 downto 0); -- Estado actual de la FSM

begin

    -- Divisor de frecuencia: si CLK_DIV_MAX = 0 pasa el reloj directo para el testbench;
    -- en la FPGA cuenta flancos hasta CLK_DIV_MAX - 1 para generar un pulso lento visible
    gen_no_div : if CLK_DIV_MAX = 0 generate
        cpu_clk <= clk;
    end generate;

    gen_div : if CLK_DIV_MAX > 0 generate
        signal div_cnt : integer range 0 to CLK_DIV_MAX := 0;
        signal clk_reg : std_logic := '0';
    begin
        process(clk, rst)
        begin
            if rst = '1' then
                div_cnt <= 0;
                clk_reg <= '0';
            elsif rising_edge(clk) then
                if div_cnt = CLK_DIV_MAX - 1 then
                    div_cnt <= 0;
                    clk_reg <= not clk_reg;
                else
                    div_cnt <= div_cnt + 1;
                end if;
            end if;
        end process;
        cpu_clk <= clk_reg;
    end generate;

    -- Contador de programa: lleva la direccion de la instruccion actual o salta a imm_addr
    u_pc : entity work.pc
        port map (
            clk     => cpu_clk,
            rst     => rst,
            pc_inc  => pc_inc,
            pc_load => pc_load,
            pc_in   => imm_addr,
            pc_out  => pc_out
        );

    -- Memoria ROM: guarda las instrucciones fijas del programa (separada de la RAM de datos)
    u_rom : entity work.rom_memory
        port map (
            addr     => pc_out,
            inst_out => rom_inst
        );

    -- Registro de instruccion: congela la salida de la ROM y separa opcode, registros e inmediato
    u_ir : entity work.ir
        port map (
            clk      => cpu_clk,
            rst      => rst,
            ir_load  => ir_load,
            inst_in  => rom_inst,
            opcode   => opcode,
            rd_addr  => rd_addr,
            rs_addr  => rs_addr,
            imm_addr => imm_addr
        );

    -- Unidad de control (FSM multiciclo): activa las lineas de control en cada ciclo segun el opcode
    u_ctrl : entity work.control_unit
        port map (
            clk       => cpu_clk,
            rst       => rst,
            opcode    => opcode,
            zero_flag => zero_flag,
            pc_inc    => pc_inc,
            pc_load   => pc_load,
            ir_load   => ir_load,
            reg_write => reg_write,
            reg_src   => reg_src,
            alu_op    => alu_op,
            mem_write => mem_write,
            state_dbg => state_dbg
        );

    -- Mux de entrada al banco de registros: decide si se guarda resultado de ALU, memoria o inmediato
    with reg_src select
        reg_data_in <= alu_out         when "00",
                       mem_data_out    when "01",
                       imm_addr        when "10",
                       (others => '0') when others;

    -- Banco de 4 registros de trabajo de 8 bits (R0 a R3)
    u_reg : entity work.reg_file
        port map (
            clk       => cpu_clk,
            rst       => rst,
            reg_write => reg_write,
            rd_addr   => rd_addr,
            rs_addr   => rs_addr,
            data_in   => reg_data_in,
            rd_data   => rd_data,
            rs_data   => rs_data
        );

    -- ALU: realiza operaciones aritmeticas/logicas y actualiza zero_flag para saltos condicionales
    u_alu : entity work.alu
        port map (
            alu_op    => alu_op,
            op_a      => rd_data,
            op_b      => rs_data,
            alu_out   => alu_out,
            zero_flag => zero_flag
        );

    -- Memoria RAM y E/S mapeada en memoria: 0xF0 lee los switches y 0xF1 escribe en out_light/out_fan
    u_ram_io : entity work.ram_io_memory
        port map (
            clk       => cpu_clk,
            rst       => rst,
            mem_write => mem_write,
            addr      => imm_addr,
            data_in   => rd_data,
            data_out  => mem_data_out,
            sw_light  => sw_light,
            sw_fan    => sw_fan,
            sw_mode   => sw_mode,
            out_light => out_light,
            out_fan   => out_fan
        );

end architecture structural;