library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.cpu_pkg.all;

entity rom_memory is
    port (
        addr     : in  std_logic_vector(ADDR_WIDTH - 1 downto 0);  -- Direccion proveniente del PC
        inst_out : out std_logic_vector(INST_WIDTH - 1 downto 0)   -- Instruccion de 16 bits hacia el IR
    );
end entity rom_memory;

architecture behavioral of rom_memory is
    -- Definicion del arreglo de 64 instrucciones de 16 bits
    type rom_array_t is array (0 to 63) of std_logic_vector(INST_WIDTH - 1 downto 0);

    -- Programa precargado en ROM
    -- Formato de cada palabra: Opcode(4) & Rd(2) & Rs(2) & Inmediato/Dir(8)
    constant ROM_DATA : rom_array_t := (
        -- Seleccion de modo (lectura de switches en 0xF0)
        0  => OP_LOAD  & R0   & "00" & ADDR_SW_IN,   -- R0 <= Switches
        1  => OP_LDI   & R1   & "00" & x"04",        -- Mascara bit 2 (Modo)
        2  => OP_AND   & R1   & R0   & x"00",        -- R1 <= R1 and R0
        3  => OP_JZ    & "00" & "00" & x"05",        -- Si Modo = 0 (Manual), salta a dir 5
        4  => OP_JMP   & "00" & "00" & x"09",        -- Si Modo = 1 (Auto), salta a dir 9

        -- Rutina Modo Manual (dir 5 a 8)
        5  => OP_LDI   & R1   & "00" & x"03",        -- Mascara bits 1 y 0 (Vent y Luz)
        6  => OP_AND   & R0   & R1   & x"00",        -- Filtra estado de switches
        7  => OP_STORE & R0   & "00" & ADDR_ACT_OUT, -- Escribe directo en salidas (0xF1)
        8  => OP_JMP   & "00" & "00" & x"00",        -- Vuelve a leer switches

        -- Rutina Modo Automatico - Fase 1: Solo iluminacion (dir 9 a 16)
        9  => OP_LDI   & R0   & "00" & x"01",        -- Luz ON, Ventilador OFF
        10 => OP_STORE & R0   & "00" & ADDR_ACT_OUT, -- Envia a salidas
        11 => OP_STORE & R0   & "00" & x"00",        -- Guarda estado en RAM[0]
        12 => OP_LDI   & R2   & "00" & x"05",        -- Tiempo de espera (5 ciclos)
        13 => OP_LDI   & R3   & "00" & x"01",        -- Paso de decremento
        14 => OP_SUB   & R2   & R3   & x"00",        -- R2 <= R2 - 1
        15 => OP_JZ    & "00" & "00" & x"11",        -- Si R2 = 0, pasa a Fase 2 (dir 17)
        16 => OP_JMP   & "00" & "00" & x"0E",        -- Sigue esperando (dir 14)

        -- Fase 2: Iluminacion y ventilacion encendidas (dir 17 a 23)
        17 => OP_LDI   & R0   & "00" & x"03",        -- Luz ON, Ventilador ON
        18 => OP_STORE & R0   & "00" & ADDR_ACT_OUT, -- Envia a salidas
        19 => OP_STORE & R0   & "00" & x"00",        -- Guarda estado en RAM[0]
        20 => OP_LDI   & R2   & "00" & x"05",        -- Tiempo de espera
        21 => OP_SUB   & R2   & R3   & x"00",        -- R2 <= R2 - 1
        22 => OP_JZ    & "00" & "00" & x"18",        -- Si R2 = 0, pasa a Fase 3 (dir 24)
        23 => OP_JMP   & "00" & "00" & x"15",        -- Sigue esperando (dir 21)

        -- Fase 3: Solo ventilacion para extraer aire (dir 24 a 30)
        24 => OP_LDI   & R0   & "00" & x"02",        -- Luz OFF, Ventilador ON
        25 => OP_STORE & R0   & "00" & ADDR_ACT_OUT, -- Envia a salidas
        26 => OP_STORE & R0   & "00" & x"00",        -- Guarda estado en RAM[0]
        27 => OP_LDI   & R2   & "00" & x"05",        -- Tiempo de espera
        28 => OP_SUB   & R2   & R3   & x"00",        -- R2 <= R2 - 1
        29 => OP_JZ    & "00" & "00" & x"00",        -- Vuelve al inicio (dir 0) a revisar modo
        30 => OP_JMP   & "00" & "00" & x"1C",        -- Sigue esperando (dir 28)

        -- Posiciones restantes rellenas con NOP
        others => OP_NOP & "0000" & x"00"
    );

begin

    -- Lectura combinacional con proteccion de rango (0..63)
    process(addr)
        variable idx : integer;
    begin
        idx := to_integer(unsigned(addr));
        if idx < 64 then
            inst_out <= ROM_DATA(idx);
        else
            inst_out <= OP_NOP & "0000" & x"00";
        end if;
    end process;

end architecture behavioral;