-- Decodificador hexadecimal a 7 segmentos (0..F)
-- Salida ACTIVA EN BAJO ('0' = segmento encendido)
library IEEE;
use IEEE.std_logic_1164.all;

entity Deco7segH is
    port (
        hex : in  std_logic_vector(3 downto 0);
        seg : out std_logic_vector(6 downto 0)
    );
end Deco7segH;

architecture arch_Deco7segH of Deco7segH is
    signal seg_n : std_logic_vector(6 downto 0);   --  g f e d c b a
begin
    with hex select
        seg_n <= "1000000" when x"0",
                 "1111001" when x"1",
                 "0100100" when x"2",
                 "0110000" when x"3",
                 "0011001" when x"4",
                 "0010010" when x"5",
                 "0000010" when x"6",
                 "1111000" when x"7",
                 "0000000" when x"8",
                 "0010000" when x"9",
                 "0001000" when x"A",
                 "0000011" when x"B",
                 "1000110" when x"C",
                 "0100001" when x"D",
                 "0000110" when x"E",
                 "0001110" when x"F",
                 "1111111" when others;
    seg <= seg_n;
end arch_Deco7segH;