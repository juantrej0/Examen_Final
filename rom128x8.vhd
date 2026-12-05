-- ROM sincrona de 128 x 8 (direcciones 0..127 = 00h..7Fh)
-- enable interno EN + proceso sincrono.
-- Solo las direcciones 0 a 5 tienen contenido; el resto vale 00h.
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity rom128x8 is
    port (
        clock    : in  std_logic;
        address  : in  std_logic_vector(7 downto 0);
        data_out : out std_logic_vector(7 downto 0)
    );
end rom128x8;

architecture arch_rom128x8 of rom128x8 is
    type rom_type is array (0 to 127) of std_logic_vector(7 downto 0);
    constant ROM : rom_type := (
        0      => x"A1",     -- <-- Se define unos determinados valores, se puede hacer en mas direcciones 
        1      => x"B2",
        2      => x"C3",
        3      => x"D4",
        4      => x"E5",
        5      => x"F6",
        others => x"00");
    signal EN : std_logic;
begin
    enable : process (address)
    begin
        if ((to_integer(unsigned(address)) >= 0) and
            (to_integer(unsigned(address)) <= 127)) then
            EN <= '1';
        else
            EN <= '0';
        end if;
    end process;

    memory : process (clock)
    begin
        if (clock'event and clock = '1') then
            if (EN = '1') then
                data_out <= ROM(to_integer(unsigned(address)));
            end if;
        end if;
    end process;
end arch_rom128x8;