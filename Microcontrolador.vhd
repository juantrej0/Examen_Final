-- TOP del sistema completo: MEMORIA (ROM + RAM) + ALU en un solo proyecto (DE0)
-- Instancia los modulos ya probados "Memoria" y "Alu_plus".
--
-- BUTTON2 cambia de modo cada vez que se oprime.  LEDG9 encendido = modo ALU.
--
--                 MODO MEMORIA (LEDG9 apagado)     MODO ALU (LEDG9 encendido)
--  SW0-SW7        direccion                        Registro A
--  Dip switch     dato a escribir (data_in)        Registro B
--  SW8            WE: 1 escribir, 0 leer           ALU_Sel(0): 0 suma, 1 resta
--  SW9            reset de la salida               ALU_Sel(1)  (bit2 = GND)
--  clk (CLOCK_50) reloj de la placa (PIN_G21)      (no se usa)
--  HEX3-HEX2      data_out                         ALU_Result
--  HEX1-HEX0      direccion                        Registro B
--  LEDG0-LEDG7    dato del dip switch              LEDG3..0 = N Z V C
--
-- Mapa: 00h-7Fh ROM (0-127) | 80h-DFh RAM (128-223) | E0h-FFh sin memoria (00h)
-- La RAM conserva lo guardado al pasar a modo ALU y volver.
--
-- Archivos: Microcontrolador, Memoria, Alu_plus, rom128x8, ram96x8, Deco7segH
library IEEE;
use IEEE.std_logic_1164.all;

entity Microcontrolador is
    generic (DIP_ACTIVO_BAJO : boolean := true);  -- pull-up + switch a GND: ON = '0'
    port (
        clk        : in  std_logic;                     -- CLOCK_50 (PIN_G21)
        boton_modo : in  std_logic;                     -- BUTTON2 (activo en bajo)
        sw         : in  std_logic_vector(9 downto 0);  -- SW9..SW0
        dip        : in  std_logic_vector(7 downto 0);  -- dip switch en GPIO0_D0..D7
        ledg       : out std_logic_vector(9 downto 0);  -- LEDG9..LEDG0
        hex0, hex1, hex2, hex3 : out std_logic_vector(6 downto 0)
    );
end Microcontrolador;

architecture arch_microcontrolador of Microcontrolador is
    component Memoria is
        port (
            clk     : in  std_logic;
            reset   : in  std_logic;
            we      : in  std_logic;
            address : in  std_logic_vector(7 downto 0);
            data_in : in  std_logic_vector(7 downto 0);
            leds    : out std_logic_vector(7 downto 0);
            hex0, hex1, hex2, hex3 : out std_logic_vector(6 downto 0));
    end component;

    component Alu_plus is
        port (A, B    : in  std_logic_vector(7 downto 0);
              ALU_Sel : in  std_logic_vector(2 downto 0);
              Result  : out std_logic_vector(7 downto 0);
              NZVC    : out std_logic_vector(3 downto 0));
    end component;

    component Deco7segH is
        port (hex : in std_logic_vector(3 downto 0);
              seg : out std_logic_vector(6 downto 0));
    end component;

    signal modo    : std_logic := '0';                  -- 0 = memoria, 1 = ALU
    signal dato    : std_logic_vector(7 downto 0);      -- dip ya corregido
    signal sw_bajo : std_logic_vector(7 downto 0);      -- SW7..SW0

    -- memoria
    signal we_mem, reset_mem : std_logic;
    signal mem_leds : std_logic_vector(7 downto 0);
    signal mem_h0, mem_h1, mem_h2, mem_h3 : std_logic_vector(6 downto 0);

    -- ALU
    signal alu_sel : std_logic_vector(2 downto 0);
    signal alu_res : std_logic_vector(7 downto 0);
    signal nzvc    : std_logic_vector(3 downto 0);
    signal alu_h0, alu_h1, alu_h2, alu_h3 : std_logic_vector(6 downto 0);
begin
    ---------------------------------------------------------------- entradas
    dato    <= not dip when DIP_ACTIVO_BAJO else dip;
    sw_bajo <= sw(7 downto 0);

    -- BUTTON2 da un pulso en '0' al oprimirlo (ya trae antirrebote en la DE0)
    CAMBIO_MODO : process (boton_modo)
    begin
        if (boton_modo'event and boton_modo = '0') then
            modo <= not modo;
        end if;
    end process;

    ---------------------------------------------------------------- MEMORIA
    -- En modo ALU se bloquea la escritura y el reset para no dañar la RAM
    we_mem    <= sw(8) and not modo;
    reset_mem <= sw(9) and not modo;

    U_MEM : Memoria port map (
        clk     => clk,
        reset   => reset_mem,
        we      => we_mem,
        address => sw_bajo,
        data_in => dato,
        leds    => mem_leds,
        hex0    => mem_h0,
        hex1    => mem_h1,
        hex2    => mem_h2,
        hex3    => mem_h3);

    ---------------------------------------------------------------- ALU
    alu_sel <= '0' & sw(9) & sw(8);                      -- bit2 a GND

    U_ALU : Alu_plus port map (
        A       => sw_bajo,
        B       => dato,
        ALU_Sel => alu_sel,
        Result  => alu_res,
        NZVC    => nzvc);

    A3 : Deco7segH port map (alu_res(7 downto 4), alu_h3);   -- resultado
    A2 : Deco7segH port map (alu_res(3 downto 0), alu_h2);
    A1 : Deco7segH port map (dato(7 downto 4),    alu_h1);   -- registro B
    A0 : Deco7segH port map (dato(3 downto 0),    alu_h0);

    ---------------------------------------------------------------- salidas
    hex3 <= mem_h3 when modo = '0' else alu_h3;
    hex2 <= mem_h2 when modo = '0' else alu_h2;
    hex1 <= mem_h1 when modo = '0' else alu_h1;
    hex0 <= mem_h0 when modo = '0' else alu_h0;

    ledg(7 downto 0) <= mem_leds when modo = '0' else "0000" & nzvc;
    ledg(8)          <= '0';
    ledg(9)          <= modo;
end arch_microcontrolador;