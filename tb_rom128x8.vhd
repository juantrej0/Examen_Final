-- Testbench de rom128x8 (ROM sincrona 128 x 8)
-- Verifica: datos de las direcciones 0..5, contenido 00h en 6..127,
-- y que fuera de rango (128..255) la salida NO cambia (EN = '0').
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_rom128x8 is
end tb_rom128x8;

architecture sim of tb_rom128x8 is
    signal clock    : std_logic := '0';
    signal address  : std_logic_vector(7 downto 0) := (others => '0');
    signal data_out : std_logic_vector(7 downto 0);
    signal fin      : boolean := false;

    constant T : time := 20 ns;

    type vec6 is array (0 to 5) of std_logic_vector(7 downto 0);
    constant esperado : vec6 := (x"A1", x"B2", x"C3", x"D4", x"E5", x"F6");
begin
    clock <= not clock after T / 2 when not fin;

    uut : entity work.rom128x8
        port map (clock => clock, address => address, data_out => data_out);

    estimulo : process
        variable errores : integer := 0;

        procedure leer (dir : integer) is
        begin
            address <= std_logic_vector(to_unsigned(dir, 8));
            wait until rising_edge(clock);
            wait for 1 ns;
        end procedure;

        procedure verifica (ok : boolean; msg : string) is
        begin
            if not ok then
                errores := errores + 1;
                report "FALLO: " & msg severity error;
            end if;
        end procedure;
    begin
        wait for 2 * T;

        -- 1) Contenido definido: direcciones 0..5
        for i in 0 to 5 loop
            leer(i);
            verifica(data_out = esperado(i),
                     "ROM(" & integer'image(i) & ") = " &
                     integer'image(to_integer(unsigned(data_out))) & " (decimal)");
        end loop;

        -- 2) Resto de la ROM (6..127) vale 00h
        for i in 6 to 127 loop
            leer(i);
            verifica(data_out = x"00", "ROM(" & integer'image(i) & ") debe ser 00h");
        end loop;

        -- 3) Fuera de rango: la salida conserva el ultimo valor leido
        leer(5);                                   -- F6
        verifica(data_out = x"F6", "lectura previa de ROM(5)");
        leer(128);
        verifica(data_out = x"F6", "dir 128 no debe cambiar la salida");
        leer(200);
        verifica(data_out = x"F6", "dir 200 no debe cambiar la salida");
        leer(255);
        verifica(data_out = x"F6", "dir 255 no debe cambiar la salida");

        -- 4) Al volver al rango, la lectura se actualiza
        leer(0);
        verifica(data_out = x"A1", "ROM(0) tras volver al rango");
        leer(127);
        verifica(data_out = x"00", "ROM(127) = 00h");

        if errores = 0 then
            report "tb_rom128x8: TODAS LAS PRUEBAS PASARON" severity note;
        else
            report "tb_rom128x8: " & integer'image(errores) & " FALLO(S)" severity error;
        end if;
        fin <= true;
        wait;
    end process;
end sim;
