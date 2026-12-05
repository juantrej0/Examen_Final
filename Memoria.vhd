--   Memoria 
--   address (SW0-SW7)  : direccion de 8 bits
--   data_in (dip switch externo) : dato de 8 bits (se refleja en LEDs)
--   we      (SW8)      : '1' = escribir (solo RAM), '0' = leer
--   reset   (SW9)      : '1' = borra la RAM (todo a 00h) y la salida
--   clk                : reloj
--   Display3-2 = data_out, Display1-0 = address
-- Mapa: 00h-7Fh ROM | 80h-DFh RAM (128-223) | E0h-FFh sin memoria (lee 00h)
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity Memoria is
    port (
        clk     : in  std_logic;
        reset   : in  std_logic;
        we      : in  std_logic;
        address : in  std_logic_vector(7 downto 0);
        data_in : in  std_logic_vector(7 downto 0);
        leds    : out std_logic_vector(7 downto 0);
        hex0, hex1, hex2, hex3 : out std_logic_vector(6 downto 0)
    );
end Memoria;

architecture arch_Memoria of Memoria is

    component rom128x8 is
        port (clock : in std_logic;
              address : in std_logic_vector(7 downto 0);
              data_out : out std_logic_vector(7 downto 0));
    end component;

    component ram96x8 is
        port (clock : in std_logic;
              reset : in std_logic;
              address : in std_logic_vector(7 downto 0);
              data_in : in std_logic_vector(7 downto 0);
              WE : in std_logic;
              data_out : out std_logic_vector(7 downto 0));
    end component;

    component Deco7segH is
        port (hex : in std_logic_vector(3 downto 0);
              seg : out std_logic_vector(6 downto 0));
    end component;

    signal rom_out, ram_out, data_out : std_logic_vector(7 downto 0);
    signal sel     : std_logic_vector(1 downto 0) := "00";  -- 01=ROM, 10=RAM, 00=nada
    signal addr_u  : unsigned(7 downto 0);

begin
    addr_u <= unsigned(address);
    leds   <= data_in;                                   -- LEDs muestran el dato de entrada

    -- Cada memoria tiene su propio enable interno (como en el libro, 13.3.3)
    U_ROM : rom128x8 port map (clk, address, rom_out);
    U_RAM : ram96x8  port map (clk, reset, address, data_in, we, ram_out);

    -- Las memorias son sincronas: el selector se registra igual que su salida
    SELECTOR : process (clk)
    begin
        if (clk'event and clk = '1') then
            if (reset = '1') then
                sel <= "00";
            elsif (addr_u <= 127) then
                sel <= "01";
            elsif (addr_u <= 223) then
                sel <= "10";
            else
                sel <= "00";
            end if;
        end if;
    end process;

    with sel select
        data_out <= rom_out    when "01",
                    ram_out    when "10",
                    x"00"      when others;

    -- Displays
    D3 : Deco7segH port map (data_out(7 downto 4), hex3);
    D2 : Deco7segH port map (data_out(3 downto 0), hex2);
    D1 : Deco7segH port map (address(7 downto 4),  hex1);
    D0 : Deco7segH port map (address(3 downto 0),  hex0);
end arch_Memoria;