library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.cpu_pkg.all;

entity ir is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        ir_load  : in  std_logic; -- Habilita la captura de la instruccion en FETCH
        inst_in  : in  std_logic_vector(INST_WIDTH - 1 downto 0);
        opcode   : out std_logic_vector(3 downto 0);
        rd_addr  : out reg_addr_t;
        rs_addr  : out reg_addr_t;
        imm_addr : out std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity ir;

architecture behavioral of ir is
    signal ir_reg : std_logic_vector(INST_WIDTH - 1 downto 0) := (others => '0');
begin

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

    -- Decodificacion de campos de la instruccion
    opcode   <= ir_reg(15 downto 12);
    rd_addr  <= ir_reg(11 downto 10);
    rs_addr  <= ir_reg(9 downto 8);
    imm_addr <= ir_reg(7 downto 0);

end architecture behavioral;