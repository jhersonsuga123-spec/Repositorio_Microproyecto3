library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

package cpu_pkg is

    -- Anchos de datos y memoria (Arquitectura Harvard de 8 bits)
    constant DATA_WIDTH : integer := 8;  -- Ancho del bus de datos y registros
    constant ADDR_WIDTH : integer := 8;  -- Ancho del bus de direcciones (RAM/ROM)
    constant INST_WIDTH : integer := 16; -- Formato: [15:12 Opcode | 11:10 Rd | 9:8 Rs | 7:0 Inmediato/Dir]

    -- Codigos de operacion (Opcodes de 4 bits)
    constant OP_NOP   : std_logic_vector(3 downto 0) := "0000"; -- No operacion
    constant OP_LDI   : std_logic_vector(3 downto 0) := "0001"; -- Cargar inmediato en Rd
    constant OP_LOAD  : std_logic_vector(3 downto 0) := "0010"; -- Leer de RAM o switches hacia Rd
    constant OP_STORE : std_logic_vector(3 downto 0) := "0011"; -- Guardar Rd en RAM o salidas
    constant OP_ADD   : std_logic_vector(3 downto 0) := "0100"; -- Rd = Rd + Rs
    constant OP_SUB   : std_logic_vector(3 downto 0) := "0101"; -- Rd = Rd - Rs
    constant OP_AND   : std_logic_vector(3 downto 0) := "0110"; -- Rd = Rd and Rs
    constant OP_OR    : std_logic_vector(3 downto 0) := "0111"; -- Rd = Rd or Rs
    constant OP_XOR   : std_logic_vector(3 downto 0) := "1000"; -- Rd = Rd xor Rs
    constant OP_JMP   : std_logic_vector(3 downto 0) := "1001"; -- Salto incondicional
    constant OP_JZ    : std_logic_vector(3 downto 0) := "1010"; -- Salto si bandera Zero = 1

    -- Codigos de seleccion para las operaciones de la ALU
    constant ALU_PASS : std_logic_vector(2 downto 0) := "000"; -- Pasa operando A directo
    constant ALU_ADD  : std_logic_vector(2 downto 0) := "001"; -- Suma sin signo
    constant ALU_SUB  : std_logic_vector(2 downto 0) := "010"; -- Resta sin signo
    constant ALU_AND  : std_logic_vector(2 downto 0) := "011"; -- AND bit a bit
    constant ALU_OR   : std_logic_vector(2 downto 0) := "100"; -- OR bit a bit
    constant ALU_XOR  : std_logic_vector(2 downto 0) := "101"; -- XOR bit a bit

    -- Direcciones del banco de registros (4 registros de proposito general: R0 a R3)
    subtype reg_addr_t is std_logic_vector(1 downto 0);
    constant R0 : reg_addr_t := "00";
    constant R1 : reg_addr_t := "01";
    constant R2 : reg_addr_t := "10";
    constant R3 : reg_addr_t := "11";

    -- Direcciones mapeadas en memoria para E/S (el rango 0x00 a 0xEF queda libre para RAM)
    -- Switches: bit 0 = luz, bit 1 = ventilador, bit 2 = modo (0 manual, 1 auto)
    constant ADDR_SW_IN   : std_logic_vector(7 downto 0) := x"F0";
    -- Actuadores: bit 0 = salida luz, bit 1 = salida ventilador
    constant ADDR_ACT_OUT : std_logic_vector(7 downto 0) := x"F1";

    -- Estados principales del ciclo de instruccion en la unidad de control
    type state_type is (S_FETCH, S_DECODE, S_EXECUTE);

end package cpu_pkg;