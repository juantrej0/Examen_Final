-- ALU_Sel = "000" suma | "001" resta | otro: Result=00h, flags=0
-- NZVC(3)=N  NZVC(2)=Z  NZVC(1)=V  NZVC(0)=C  (en resta, C = prestamo/borrow)
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity Alu_plus is
    port (
        A, B    : in  std_logic_vector(7 downto 0);
        ALU_Sel : in  std_logic_vector(2 downto 0);
        Result  : out std_logic_vector(7 downto 0);
        NZVC    : out std_logic_vector(3 downto 0)
    );
end Alu_plus;

architecture arch_Alu_plus of Alu_plus is
begin

    ALU_PROCESS : process (A, B, ALU_Sel)
        variable Sum_uns : unsigned(8 downto 0);
    begin
        -- valores por defecto (evitan latches)
        Result  <= x"00";
        NZVC    <= "0000";
        Sum_uns := (others => '0');

        if (ALU_Sel = "000") then                           -- SUMA
            Sum_uns := unsigned('0' & A) + unsigned('0' & B);
            Result  <= std_logic_vector(Sum_uns(7 downto 0));

            -- N
            NZVC(3) <= Sum_uns(7);

            -- Z
            if (Sum_uns(7 downto 0) = x"00") then
                NZVC(2) <= '1';
            else
                NZVC(2) <= '0';
            end if;

            -- V
            if ((A(7) = '0' and B(7) = '0' and Sum_uns(7) = '1') or
                (A(7) = '1' and B(7) = '1' and Sum_uns(7) = '0')) then
                NZVC(1) <= '1';
            else
                NZVC(1) <= '0';
            end if;

            -- C
            NZVC(0) <= Sum_uns(8);

        elsif (ALU_Sel = "001") then                        -- RESTA (A - B)
            Sum_uns := unsigned('0' & A) - unsigned('0' & B);
            Result  <= std_logic_vector(Sum_uns(7 downto 0));

            -- N
            NZVC(3) <= Sum_uns(7);

            -- Z
            if (Sum_uns(7 downto 0) = x"00") then
                NZVC(2) <= '1';
            else
                NZVC(2) <= '0';
            end if;

            -- V
            if ((A(7) = '0' and B(7) = '1' and Sum_uns(7) = '1') or
                (A(7) = '1' and B(7) = '0' and Sum_uns(7) = '0')) then
                NZVC(1) <= '1';
            else
                NZVC(1) <= '0';
            end if;

            -- C (borrow)
            NZVC(0) <= Sum_uns(8);

        end if;
    end process;

end arch_Alu_plus;