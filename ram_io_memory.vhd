library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity ram_io_memory is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        mem_write : in  std_logic;
        addr      : in  std_logic_vector(ADDR_WIDTH - 1 downto 0);
        data_in   : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        data_out  : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        -- Entradas fisicas (Switches)
        sw_light  : in  std_logic;
        sw_fan    : in  std_logic;
        sw_mode   : in  std_logic; -- 0: Manual, 1: Automatico
        -- Salidas fisicas (Actuadores)
        out_light : out std_logic;
        out_fan   : out std_logic
    );
end entity ram_io_memory;

architecture behavioral of ram_io_memory is
    type ram_array_t is array (0 to 239) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal ram     : ram_array_t := (others => (others => '0'));
    signal act_reg : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
begin

    -- Escritura sincrona en RAM (0x00..0xEF) o registro de salidas (0xF1)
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

    -- Lectura combinacional de switches (0xF0), registro de salida (0xF1) o RAM
    process(addr, ram, act_reg, sw_light, sw_fan, sw_mode)
    begin
        if addr = ADDR_SW_IN then
            data_out <= "00000" & sw_mode & sw_fan & sw_light;
        elsif addr = ADDR_ACT_OUT then
            data_out <= act_reg;
        elsif unsigned(addr) < 240 then
            data_out <= ram(to_integer(unsigned(addr)));
        else
            data_out <= (others => '0');
        end if;
    end process;

    -- Asignacion hacia los pines externos
    out_light <= act_reg(0);
    out_fan   <= act_reg(1);

end architecture behavioral;