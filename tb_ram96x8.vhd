-- Testbench de ram96x8 (RAM sincrona 96 x 8, direcciones 128..223, con reset que borra)
-- Verifica: reset, escritura/lectura, limites 128 y 223, escrituras fuera de rango,
-- que escribir no cambia data_out, patron completo en las 96 posiciones y
-- prioridad del reset sobre la escritura.
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_ram96x8 is
end tb_ram96x8;

architecture sim of tb_ram96x8 is
    signal clock    : std_logic := '0';
    signal reset    : std_logic := '0';
    signal address  : std_logic_vector(7 downto 0) := (others => '0');
    signal data_in  : std_logic_vector(7 downto 0) := (others => '0');
    signal WE       : std_logic := '0';
    signal data_out : std_logic_vector(7 downto 0);
    signal fin      : boolean := false;

    constant T : time := 20 ns;
begin
    clock <= not clock after T / 2 when not fin;

    uut : entity work.ram96x8
        port map (clock => clock, reset => reset, address => address,
                  data_in => data_in, WE => WE, data_out => data_out);

    estimulo : process
        variable errores : integer := 0;

        procedure verifica (ok : boolean; msg : string) is
        begin
            if not ok then
                errores := errores + 1;
                report "FALLO: " & msg severity error;
            end if;
        end procedure;

        procedure escribir (dir : integer; dato : integer) is
        begin
            address <= std_logic_vector(to_unsigned(dir, 8));
            data_in <= std_logic_vector(to_unsigned(dato, 8));
            WE      <= '1';
            wait until rising_edge(clock);
            wait for 1 ns;
            WE      <= '0';
        end procedure;

        procedure leer (dir : integer) is
        begin
            address <= std_logic_vector(to_unsigned(dir, 8));
            WE      <= '0';
            wait until rising_edge(clock);
            wait for 1 ns;
        end procedure;

        procedure limpiar is
        begin
            reset <= '1';
            wait until rising_edge(clock);
            wait for 1 ns;
            reset <= '0';
        end procedure;

        function patron (dir : integer) return integer is
        begin
            return (dir * 7 + 3) mod 256;
        end function;
    begin
        wait for 2 * T;

        -- 1) Reset inicial: salida y RAM en 00h
        limpiar;
        verifica(data_out = x"00", "salida = 00h tras reset");
        for i in 128 to 223 loop
            leer(i);
            verifica(data_out = x"00", "RAM(" & integer'image(i) & ") = 00h tras reset");
        end loop;

        -- 2) Escritura y lectura basicas (ejemplos del tablero: 200 -> 7A, 205 -> C6)
        escribir(200, 16#7A#);
        leer(200);
        verifica(data_out = x"7A", "RAM(200) = 7Ah");
        escribir(205, 16#C6#);
        leer(205);
        verifica(data_out = x"C6", "RAM(205) = C6h");
        leer(200);
        verifica(data_out = x"7A", "RAM(200) conserva 7Ah");

        -- 3) Escribir NO actualiza data_out (conserva la ultima lectura)
        leer(200);                                  -- data_out = 7A
        escribir(201, 16#55#);
        verifica(data_out = x"7A", "data_out no cambia durante una escritura");
        leer(201);
        verifica(data_out = x"55", "RAM(201) = 55h");

        -- 4) Limites del rango: 128 y 223
        escribir(128, 16#11#);
        escribir(223, 16#EE#);
        leer(128);
        verifica(data_out = x"11", "RAM(128) = 11h (primera posicion)");
        leer(223);
        verifica(data_out = x"EE", "RAM(223) = EEh (ultima posicion)");

        -- 5) Fuera de rango: escribir no tiene efecto y leer no actualiza la salida
        leer(200);                                  -- data_out = 7A
        escribir(127, 16#99#);
        escribir(224, 16#99#);
        escribir(255, 16#99#);
        leer(127);
        verifica(data_out = x"7A", "dir 127: la salida no debe cambiar");
        leer(224);
        verifica(data_out = x"7A", "dir 224: la salida no debe cambiar");
        leer(255);
        verifica(data_out = x"7A", "dir 255: la salida no debe cambiar");
        leer(128);
        verifica(data_out = x"11", "RAM(128) intacta tras escrituras fuera de rango");
        leer(223);
        verifica(data_out = x"EE", "RAM(223) intacta tras escrituras fuera de rango");

        -- 6) Patron completo en las 96 posiciones
        for i in 128 to 223 loop
            escribir(i, patron(i));
        end loop;
        for i in 128 to 223 loop
            leer(i);
            verifica(to_integer(unsigned(data_out)) = patron(i),
                     "patron en RAM(" & integer'image(i) & ")");
        end loop;

        -- 7) Reset borra toda la RAM
        limpiar;
        verifica(data_out = x"00", "salida = 00h tras segundo reset");
        for i in 128 to 223 loop
            leer(i);
            verifica(data_out = x"00", "RAM(" & integer'image(i) & ") = 00h tras segundo reset");
        end loop;

        -- 8) El reset tiene prioridad sobre una escritura simultanea
        address <= std_logic_vector(to_unsigned(200, 8));
        data_in <= x"FF";
        WE      <= '1';
        reset   <= '1';
        wait until rising_edge(clock);
        wait for 1 ns;
        reset   <= '0';
        WE      <= '0';
        leer(200);
        verifica(data_out = x"00", "reset con WE='1' no debe escribir");

        if errores = 0 then
            report "tb_ram96x8: TODAS LAS PRUEBAS PASARON" severity note;
        else
            report "tb_ram96x8: " & integer'image(errores) & " FALLO(S)" severity error;
        end if;
        fin <= true;
        wait;
    end process;
end sim;
