-- RAM (R/W) sincrona de 96 x 8 (direcciones 128..223 = 80h..DFh)
-- array (128 to 223), enable interno EN,
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity ram96x8 is
    port (
        clock    : in  std_logic;
        reset    : in  std_logic;
        address  : in  std_logic_vector(7 downto 0);
        data_in  : in  std_logic_vector(7 downto 0);
        WE       : in  std_logic;
        data_out : out std_logic_vector(7 downto 0)
    );
end ram96x8;

architecture arch_ram96x8 of ram96x8 is
    type rw_type is array (128 to 223) of std_logic_vector(7 downto 0);
    signal RW : rw_type := (others => x"00");
    signal EN : std_logic;
begin
    enable : process (address)
    begin
        if ((to_integer(unsigned(address)) >= 128) and
            (to_integer(unsigned(address)) <= 223)) then
            EN <= '1';
        else
            EN <= '0';
        end if;
    end process;

    memory : process (clock)
    begin
        if (clock'event and clock = '1') then
            if (reset = '1') then
                RW       <= (others => x"00");   -- borra toda la RAM
                data_out <= x"00";
            elsif (EN = '1' and WE = '1') then
                RW(to_integer(unsigned(address))) <= data_in;
            elsif (EN = '1' and WE = '0') then
                data_out <= RW(to_integer(unsigned(address)));
            end if;
        end if;
    end process;
end arch_ram96x8;
