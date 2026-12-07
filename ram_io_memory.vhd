library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity ram_io_memory is
    port (
        clk       : in  std_logic;                                  -- Reloj del sistema
        rst       : in  std_logic;                                  -- Reset asincrono (apaga actuadores)
        mem_write : in  std_logic;                                  -- Habilita escritura en RAM o actuadores
        addr      : in  std_logic_vector(ADDR_WIDTH - 1 downto 0);  -- Direccion de acceso
        data_in   : in  std_logic_vector(DATA_WIDTH - 1 downto 0);  -- Dato a escribir
        data_out  : out std_logic_vector(DATA_WIDTH - 1 downto 0);  -- Dato leido
        -- Entradas fisicas (Switches)
        sw_light  : in  std_logic;                                  -- Bit 0 de 0xF0: switch de luz
        sw_fan    : in  std_logic;                                  -- Bit 1 de 0xF0: switch de ventilador
        sw_mode   : in  std_logic;                                  -- Bit 2 de 0xF0: 0 = Manual, 1 = Automatico
        -- Salidas fisicas (Actuadores)
        out_light : out std_logic;                                  -- Bit 0 de 0xF1: salida de iluminacion
        out_fan   : out std_logic                                   -- Bit 1 de 0xF1: salida de ventilacion
    );
end entity ram_io_memory;

architecture behavioral of ram_io_memory is
    -- Arreglo de 240 posiciones de 8 bits para RAM general
    type ram_array_t is array (0 to 239) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal ram     : ram_array_t := (others => (others => '0'));
    -- Registro dedicado para retener el estado de los actuadores (dir 0xF1)
    signal act_reg : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
begin

    -- Escritura sincrona en RAM (0x00..0xEF) o registro de salidas (0xF1).
    -- Nota: el reset limpia act_reg por seguridad, pero conserva el contenido de la RAM.
    process(clk, rst)
    begin
        if rst = '1' then
            act_reg <= (others => '0');
        elsif rising_edge(clk) then
            if mem_write = '1' then
                if addr = ADDR_ACT_OUT then
                    act_reg <= data_in;
                elsif unsigned(addr) < 240 then
                    ram(to_integer(unsigned(addr))) <= data_in;
                end if;
            end if;
        end if;
    end process;

    -- Lectura combinacional segun el mapa de memoria (switches, actuadores o RAM)
    process(addr, ram, act_reg, sw_light, sw_fan, sw_mode)
    begin
        if addr = ADDR_SW_IN then
            -- Empaqueta los 3 switches en los bits menos significativos
            data_out <= "00000" & sw_mode & sw_fan & sw_light;
        elsif addr = ADDR_ACT_OUT then
            data_out <= act_reg;
        elsif unsigned(addr) < 240 then
            data_out <= ram(to_integer(unsigned(addr)));
        else
            -- Direcciones no mapeadas devuelven cero
            data_out <= (others => '0');
        end if;
    end process;

    -- Asignacion directa del registro de actuadores hacia los pines externos
    out_light <= act_reg(0);
    out_fan   <= act_reg(1);

end architecture behavioral;