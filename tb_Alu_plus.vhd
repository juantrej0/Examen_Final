-- Testbench de Alu_plus (suma y resta de 8 bits con banderas NZVC)
-- Parte 1: casos dirigidos (los ejemplos de la explicacion).
-- Parte 2: prueba exhaustiva de las 65536 combinaciones (A, B) para suma y resta,
--          comparando contra un modelo calculado con enteros.
-- NZVC(3)=N  NZVC(2)=Z  NZVC(1)=V  NZVC(0)=C  (en resta C = prestamo)
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_Alu_plus is
end tb_Alu_plus;

architecture sim of tb_Alu_plus is
    signal A, B    : std_logic_vector(7 downto 0) := (others => '0');
    signal ALU_Sel : std_logic_vector(2 downto 0) := "000";
    signal Result  : std_logic_vector(7 downto 0);
    signal NZVC    : std_logic_vector(3 downto 0);
begin
    uut : entity work.Alu_plus
        port map (A => A, B => B, ALU_Sel => ALU_Sel, Result => Result, NZVC => NZVC);

    estimulo : process
        variable errores : integer := 0;

        procedure caso (a_v, b_v : integer; sel : std_logic_vector(2 downto 0);
                        res_esp  : integer; nzvc_esp : std_logic_vector(3 downto 0);
                        nombre   : string) is
        begin
            A       <= std_logic_vector(to_unsigned(a_v, 8));
            B       <= std_logic_vector(to_unsigned(b_v, 8));
            ALU_Sel <= sel;
            wait for 10 ns;
            if (to_integer(unsigned(Result)) /= res_esp) or (NZVC /= nzvc_esp) then
                errores := errores + 1;
                report "FALLO " & nombre & ": Result=" &
                       integer'image(to_integer(unsigned(Result))) &
                       " (esperado " & integer'image(res_esp) & ")" severity error;
            end if;
        end procedure;

        function bit_de (cond : boolean) return std_logic is
        begin
            if cond then return '1'; else return '0'; end if;
        end function;

        function con_signo (x : integer) return integer is
        begin
            if x >= 128 then return x - 256; else return x; end if;
        end function;

        variable sm, rs, sa, sb, ss : integer;
        variable esp : std_logic_vector(3 downto 0);
    begin
        ------------------------------------------------------------------ Parte 1: dirigidos
        --        A    B   sel    Result  N Z V C
        caso(  5,   3, "000",   8, "0000", "5 + 3");
        caso(250,   6, "000",   0, "0101", "250 + 6");
        caso(100,  50, "000", 150, "1010", "100 + 50");
        caso(200, 100, "000",  44, "0001", "200 + 100");
        caso(128, 128, "000",   0, "0111", "128 + 128");
        caso(255,   1, "000",   0, "0101", "255 + 1");
        caso(127,   1, "000", 128, "1010", "127 + 1");
        caso(255, 255, "000", 254, "1001", "255 + 255");
        caso(  0,   0, "000",   0, "0100", "0 + 0");

        caso(  5,   5, "001",   0, "0100", "5 - 5");
        caso(  3,   5, "001", 254, "1001", "3 - 5");
        caso(  0,   1, "001", 255, "1001", "0 - 1");
        caso(  5, 161, "001", 100, "0001", "5 - 161");
        caso(128,   1, "001", 127, "0010", "128 - 1");
        caso(  0, 128, "001", 128, "1011", "0 - 128");
        caso(255, 255, "001",   0, "0100", "255 - 255");
        caso(100, 156, "001", 200, "1011", "100 - 156");
        caso(  3,   8, "001", 251, "1001", "3 - 8");

        caso(255, 255, "010",   0, "0000", "ALU_Sel = 010");
        caso(255, 255, "111",   0, "0000", "ALU_Sel = 111");
        report "Parte 1 (casos dirigidos) terminada, errores = " & integer'image(errores)
               severity note;

        ------------------------------------------------------------------ Parte 2: exhaustiva
        for ia in 0 to 255 loop
            for ib in 0 to 255 loop
                A <= std_logic_vector(to_unsigned(ia, 8));
                B <= std_logic_vector(to_unsigned(ib, 8));
                sa := con_signo(ia);
                sb := con_signo(ib);

                -- SUMA
                ALU_Sel <= "000";
                wait for 1 ns;
                sm := ia + ib;
                rs := sm mod 256;
                ss := sa + sb;
                esp := bit_de(rs >= 128) & bit_de(rs = 0) &
                       bit_de(ss > 127 or ss < -128) & bit_de(sm > 255);
                if (to_integer(unsigned(Result)) /= rs) or (NZVC /= esp) then
                    errores := errores + 1;
                    report "FALLO exhaustivo SUMA " & integer'image(ia) & " + " & integer'image(ib)
                           severity error;
                end if;

                -- RESTA
                ALU_Sel <= "001";
                wait for 1 ns;
                sm := ia - ib;
                rs := (sm + 256) mod 256;
                ss := sa - sb;
                esp := bit_de(rs >= 128) & bit_de(rs = 0) &
                       bit_de(ss > 127 or ss < -128) & bit_de(sm < 0);
                if (to_integer(unsigned(Result)) /= rs) or (NZVC /= esp) then
                    errores := errores + 1;
                    report "FALLO exhaustivo RESTA " & integer'image(ia) & " - " & integer'image(ib)
                           severity error;
                end if;
            end loop;
        end loop;

        if errores = 0 then
            report "tb_Alu_plus: TODAS LAS PRUEBAS PASARON (dirigidas + 131072 exhaustivas)"
                   severity note;
        else
            report "tb_Alu_plus: " & integer'image(errores) & " FALLO(S)" severity error;
        end if;
        wait;
    end process;
end sim;
