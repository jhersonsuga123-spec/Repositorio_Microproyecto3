library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity pc is
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        pc_inc  : in  std_logic; -- Incrementa el contador en 1
        pc_load : in  std_logic; -- Carga direccion de salto (JMP / JZ)
        pc_in   : in  std_logic_vector(ADDR_WIDTH - 1 downto 0);
        pc_out  : out std_logic_vector(ADDR_WIDTH - 1 downto 0)
    );
end entity pc;

architecture behavioral of pc is
    signal count_reg : unsigned(ADDR_WIDTH - 1 downto 0) := (others => '0');
begin

    process(clk, rst)
    begin
        if rst = '1' then
            count_reg <= (others => '0');
        elsif rising_edge(clk) then
            if pc_load = '1' then
                count_reg <= unsigned(pc_in);
            elsif pc_inc = '1' then
                count_reg <= count_reg + 1;
            end if;
        end if;
    end process;

    pc_out <= std_logic_vector(count_reg);

end architecture behavioral;