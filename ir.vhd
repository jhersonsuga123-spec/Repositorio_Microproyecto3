library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity ir is
    port (
        clk      : in  std_logic;                                  -- Reloj del sistema
        rst      : in  std_logic;                                  -- Reset asincrono activo en alto
        ir_load  : in  std_logic;                                  -- Habilita la captura de la instruccion en FETCH
        inst_in  : in  std_logic_vector(INST_WIDTH - 1 downto 0);  -- Instruccion de 16 bits desde la ROM
        opcode   : out std_logic_vector(3 downto 0);               -- Bits [15:12]: codigo de operacion
        rd_addr  : out reg_addr_t;                                 -- Bits [11:10]: registro destino (Rd)
        rs_addr  : out reg_addr_t;                                 -- Bits [9:8]: registro fuente (Rs)
        imm_addr : out std_logic_vector(DATA_WIDTH - 1 downto 0)   -- Bits [7:0]: dato inmediato o direccion
    );
end entity ir;

architecture behavioral of ir is
    -- Registro interno que retiene la instruccion actual
    signal ir_reg : std_logic_vector(INST_WIDTH - 1 downto 0) := (others => '0');
begin

    -- Captura sincrona de la instruccion con reset asincrono
    process(clk, rst)
    begin
        if rst = '1' then
            ir_reg <= (others => '0');
        elsif rising_edge(clk) then
            if ir_load = '1' then
                ir_reg <= inst_in;
            end if;
        end if;
    end process;

    -- Decodificacion combinacional de los campos de la instruccion
    opcode   <= ir_reg(15 downto 12);
    rd_addr  <= ir_reg(11 downto 10);
    rs_addr  <= ir_reg(9 downto 8);
    imm_addr <= ir_reg(7 downto 0);

end architecture behavioral;