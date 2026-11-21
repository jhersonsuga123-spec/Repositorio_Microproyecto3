library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity reg_file is
    port (
        clk       : in  std_logic;
        rst       : in  std_logic;
        reg_write : in  std_logic; -- Habilita escritura en Rd
        rd_addr   : in  reg_addr_t;
        rs_addr   : in  reg_addr_t;
        data_in   : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        rd_data   : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        rs_data   : out std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity reg_file;

architecture behavioral of reg_file is
    type reg_array_t is array (0 to 3) of std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal regs : reg_array_t := (others => (others => '0'));
begin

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

    -- Lectura asincrona de los dos operandos
    rd_data <= regs(to_integer(unsigned(rd_addr)));
    rs_data <= regs(to_integer(unsigned(rs_addr)));

end architecture behavioral;