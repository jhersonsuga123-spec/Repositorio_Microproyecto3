library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity top_level is
    generic (
        -- 1000000 para FPGA a 50 MHz (~25 Hz en CPU); usar 0 en Testbench
        CLK_DIV_MAX : integer := 1000000
    );
    port (
        clk       : in  std_logic;
        rst       : in  std_logic; -- Activo en alto
        -- Entradas fisicas (Switches)
        sw_light  : in  std_logic;
        sw_fan    : in  std_logic;
        sw_mode   : in  std_logic; -- 0: Manual, 1: Automatico
        -- Salidas fisicas hacia GPIO (Maqueta)
        out_light : out std_logic;
        out_fan   : out std_logic;
        -- Espejo opcional hacia LEDs de la FPGA
        led_light : out std_logic;
        led_fan   : out std_logic;
        -- Displays 7 segmentos (HEX1:HEX0 = PC, HEX2 = Opcode, HEX3 = Estado FSM)
        hex0      : out std_logic_vector(6 downto 0);
        hex1      : out std_logic_vector(6 downto 0);
        hex2      : out std_logic_vector(6 downto 0);
        hex3      : out std_logic_vector(6 downto 0)
    );
end entity top_level;

architecture structural of top_level is

    -- Reloj interno de la CPU
    signal cpu_clk : std_logic := '0';

    -- Buses de instrucciones y direcciones
    signal pc_out   : std_logic_vector(ADDR_WIDTH - 1 downto 0);
    signal rom_inst : std_logic_vector(INST_WIDTH - 1 downto 0);
    signal opcode   : std_logic_vector(3 downto 0);
    signal rd_addr  : reg_addr_t;
    signal rs_addr  : reg_addr_t;
    signal imm_addr : std_logic_vector(DATA_WIDTH - 1 downto 0);

    -- Buses de datos
    signal reg_data_in  : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal rd_data      : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal rs_data      : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal alu_out      : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal mem_data_out : std_logic_vector(DATA_WIDTH - 1 downto 0);

    -- Senales de control
    signal pc_inc    : std_logic;
    signal pc_load   : std_logic;
    signal ir_load   : std_logic;
    signal reg_write : std_logic;
    signal reg_src   : std_logic_vector(1 downto 0);
    signal alu_op    : std_logic_vector(2 downto 0);
    signal mem_write : std_logic;
    signal zero_flag : std_logic;
    signal state_dbg : std_logic_vector(3 downto 0);

    -- Salidas internas de actuadores
    signal light_int : std_logic;
    signal fan_int   : std_logic;

begin

    -- Divisor de reloj (bypass automatico si CLK_DIV_MAX = 0 para simulacion)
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

    -- Program Counter
    u_pc : entity work.pc
        port map (
            clk     => cpu_clk,
            rst     => rst,
            pc_inc  => pc_inc,
            pc_load => pc_load,
            pc_in   => imm_addr,
            pc_out  => pc_out
        );

    -- Memoria ROM de programa
    u_rom : entity work.rom_memory
        port map (
            addr     => pc_out,
            inst_out => rom_inst
        );

    -- Instruction Register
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

    -- Unidad de Control (FSM)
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

    -- Multiplexor de entrada al banco de registros
    with reg_src select
        reg_data_in <= alu_out         when "00",
                       mem_data_out    when "01",
                       imm_addr        when "10",
                       (others => '0') when others;

    -- Banco de registros (R0 a R3)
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

    -- Unidad Aritmetico-Logica (ALU)
    u_alu : entity work.alu
        port map (
            alu_op    => alu_op,
            op_a      => rd_data,
            op_b      => rs_data,
            alu_out   => alu_out,
            zero_flag => zero_flag
        );

    -- Memoria RAM y puertos E/S mapeados en memoria (0xF0 y 0xF1)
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
            out_light => light_int,
            out_fan   => fan_int
        );

    -- Salidas hacia maqueta y LEDs de depuracion
    out_light <= light_int;
    out_fan   <= fan_int;
    led_light <= light_int;
    led_fan   <= fan_int;

    -- Decodificadores 7 segmentos para depuracion en la DE0
    u_hex0 : entity work.dec_7seg
        port map (
            hex_in  => pc_out(3 downto 0),
            seg_out => hex0
        );

    u_hex1 : entity work.dec_7seg
        port map (
            hex_in  => pc_out(7 downto 4),
            seg_out => hex1
        );

    u_hex2 : entity work.dec_7seg
        port map (
            hex_in  => opcode,
            seg_out => hex2
        );

    u_hex3 : entity work.dec_7seg
        port map (
            hex_in  => state_dbg,
            seg_out => hex3
        );

end architecture structural;