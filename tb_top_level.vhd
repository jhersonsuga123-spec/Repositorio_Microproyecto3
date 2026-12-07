library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_top_level is
end entity tb_top_level;

architecture sim of tb_top_level is

    -- Periodo de reloj de 20 ns (equivale a 50 MHz)
    constant CLK_PERIOD : time := 20 ns;

    -- Senales de estimulo y monitoreo conectadas a la UUT
    signal clk       : std_logic := '0';
    signal rst       : std_logic := '0';
    signal sw_light  : std_logic := '0';
    signal sw_fan    : std_logic := '0';
    signal sw_mode   : std_logic := '0';
    signal out_light : std_logic;
    signal out_fan   : std_logic;
    signal led_light : std_logic;
    signal led_fan   : std_logic;
    signal hex0      : std_logic_vector(6 downto 0);
    signal hex1      : std_logic_vector(6 downto 0);
    signal hex2      : std_logic_vector(6 downto 0);
    signal hex3      : std_logic_vector(6 downto 0);

    -- Bandera para detener el generador de reloj al finalizar las pruebas
    signal sim_done  : boolean := false;

begin

    -- Instancia del sistema completo (CLK_DIV_MAX => 0 desactiva el divisor para simular rapido)
    uut : entity work.top_level
        generic map (
            CLK_DIV_MAX => 0
        )
        port map (
            clk       => clk,
            rst       => rst,
            sw_light  => sw_light,
            sw_fan    => sw_fan,
            sw_mode   => sw_mode,
            out_light => out_light,
            out_fan   => out_fan,
            led_light => led_light,
            led_fan   => led_fan,
            hex0      => hex0,
            hex1      => hex1,
            hex2      => hex2,
            hex3      => hex3
        );

    -- Generador de reloj de 50 MHz controlado por sim_done
    clk_process : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    -- Secuencia de estimulos de prueba
    stim_proc : process
    begin
        -- 1. Reset inicial: asegura condiciones conocidas en todos los registros
        rst      <= '1';
        sw_mode  <= '0';
        sw_light <= '0';
        sw_fan   <= '0';
        wait for 50 ns;
        rst <= '0';

        -- 2. Pruebas en Modo Manual (sw_mode = '0')
        -- Se prueban las 4 combinaciones de switches dejando 600 ns en cada una
        sw_light <= '1';
        sw_fan   <= '0';
        wait for 600 ns; -- Debe encender solo out_light

        sw_light <= '1';
        sw_fan   <= '1';
        wait for 600 ns; -- Deben encender out_light y out_fan

        sw_light <= '0';
        sw_fan   <= '1';
        wait for 600 ns; -- Debe encender solo out_fan

        sw_light <= '0';
        sw_fan   <= '0';
        wait for 600 ns; -- Deben apagarse ambos

        -- 3. Prueba en Modo Automatico (sw_mode = '1')
        -- Recorre Fase 1 (solo luz), Fase 2 (luz y vent), Fase 3 (solo vent)
        sw_mode <= '1';
        wait for 4200 ns;

        -- 4. Regreso a Modo Manual para verificar cambio de modo en caliente
        sw_mode  <= '0';
        sw_light <= '1';
        sw_fan   <= '0';
        wait for 700 ns;

        -- Fin de la simulacion
        sim_done <= true;
        report "Simulacion finalizada correctamente." severity note;
        wait;
    end process;

end architecture sim;