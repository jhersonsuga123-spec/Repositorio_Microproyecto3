library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity reg_file is
    port (
        clk       : in  std_logic;                                  -- Reloj del sistema
        rst       : in  std_logic;                                  -- Reset asincrono (pone R0..R3 en 0)
        reg_write : in  std_logic;                                  -- Habilita escritura en el registro Rd
        rd_addr   : in  reg_addr_t;                                 -- Direccion de registro destino / operando A
        rs_addr   : in  reg_addr_t;                                 -- Direccion de registro fuente / operando B
        data_in   : in  std_logic_vector(DATA_WIDTH - 1 downto 0);  -- Dato a guardar en Rd
        rd_data   : out std_logic_vector(DATA_WIDTH - 1 downto 0);  -- Valor actual de Rd
        rs_data   : out std_logic_vector(DATA_WIDTH - 1 downto 0)   -- Valor actual de Rs
    );
end entity reg_file;

architecture behavioral of reg_file is
    -- Arreglo interno de 4 registros de 8 bits
    type reg_array_t is array (0 to 3) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal regs : reg_array_t := (others => (others => '0'));
begin

    -- Escritura sincrona en Rd y limpieza total mediante reset asincrono
    process(clk, rst)
    begin
        if rst = '1' then
            regs <= (others => (others => '0'));
        elsif rising_edge(clk) then
            if reg_write = '1' then
                regs(to_integer(unsigned(rd_addr))) <= data_in;
            end if;
        end if;
    end process;

    -- Lectura asincrona (combinacional) de los dos operandos
    rd_data <= regs(to_integer(unsigned(rd_addr)));
    rs_data <= regs(to_integer(unsigned(rs_addr)));

end architecture behavioral;