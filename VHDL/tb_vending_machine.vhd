-- ============================================================================
-- Ten file : tb_vending_machine.vhd
-- Mo ta    : Testbench mo phong 4 kich ban cho may ban hang tu dong
--            1. Reset he thong (RSTn = 0 -> S3 -> S0)
--            2. Nhet 5k + 5k + 5k = 15k (Nha hang vua khit, khong thua)
--            3. Nhet 10k + 10k = 20k (Nha hang + tra thua 5k)
--            4. Nhet 10k roi bam CANCEL (Huy giao dich, xoa tien)
-- Chuan    : Tuong thich VHDL-93 va VHDL-2008 (EDA Playground, ModelSim, Vivado, Quartus)
-- ============================================================================

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_vending_machine is
end tb_vending_machine;

architecture behavior of tb_vending_machine is
    component vending_machine
        port (
            CLK     : in  std_logic;
            RSTn    : in  std_logic;
            C5      : in  std_logic;
            C10     : in  std_logic;
            CANCEL  : in  std_logic;
            Q       : out std_logic_vector(1 downto 0);
            S0      : out std_logic;
            S1      : out std_logic;
            S2      : out std_logic;
            S3      : out std_logic;
            M       : out std_logic_vector(3 downto 0);
            G_out   : out std_logic;
            THUA_5K : out std_logic
        );
    end component;

    signal CLK     : std_logic := '0';
    signal RSTn    : std_logic := '1';
    signal C5      : std_logic := '0';
    signal C10     : std_logic := '0';
    signal CANCEL  : std_logic := '0';
    signal Q       : std_logic_vector(1 downto 0);
    signal S0      : std_logic;
    signal S1      : std_logic;
    signal S2      : std_logic;
    signal S3      : std_logic;
    signal M       : std_logic_vector(3 downto 0);
    signal G_out   : std_logic;
    signal THUA_5K : std_logic;

    constant CLK_PERIOD : time := 100 ns;
    signal sim_done     : boolean := false;
begin

    -- Khoi tao mach can kiem tra (UUT)
    uut: vending_machine
        port map (
            CLK     => CLK,
            RSTn    => RSTn,
            C5      => C5,
            C10     => C10,
            CANCEL  => CANCEL,
            Q       => Q,
            S0      => S0,
            S1      => S1,
            S2      => S2,
            S3      => S3,
            M       => M,
            G_out   => G_out,
            THUA_5K => THUA_5K
        );

    -- Bo tao xung CLK chu ky 100 ns (dung khi sim_done = true)
    clk_process: process
    begin
        while not sim_done loop
            CLK <= '0';
            wait for CLK_PERIOD / 2;
            CLK <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    -- Kich ban kiem thu 4 luong hoat dong
    stim_proc: process
    begin
        -- ====================================================================
        -- TEST 1: Reset bat dong bo (RSTn = 0 -> S3, sau do 1 CLK -> S0)
        -- ====================================================================
        RSTn <= '0';
        wait for 30 ns;
        assert (Q = "11" and S3 = '1' and M = "0000")
            report "FAIL Test 1: RSTn=0 phai ep ve S3 va M=0000" severity error;

        wait until falling_edge(CLK);
        RSTn <= '1';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1' and M = "0000")
            report "FAIL Test 1: Sau RSTn=1 + 1 CLK phai ve S0" severity error;

        -- ====================================================================
        -- TEST 2: Nhet 5k + 5k + 5k = 15k (Nha hang khong tra thua)
        -- ====================================================================
        -- Nhet 5k lan 1 (M: 0 -> 1)
        wait until falling_edge(CLK);
        C5 <= '1';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "01" and S1 = '1' and M = "0001" and G_out = '0')
            report "FAIL Test 2 (5k #1): Phai o S1, M=0001, G=0" severity error;

        wait until falling_edge(CLK);
        C5 <= '0';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1' and M = "0001")
            report "FAIL Test 2 (5k #1): Phai ve S0 va giu M=0001" severity error;

        -- Nhet 5k lan 2 (M: 1 -> 2)
        wait until falling_edge(CLK);
        C5 <= '1';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "01" and S1 = '1' and M = "0010" and G_out = '0')
            report "FAIL Test 2 (5k #2): Phai o S1, M=0010, G=0" severity error;

        wait until falling_edge(CLK);
        C5 <= '0';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1' and M = "0010")
            report "FAIL Test 2 (5k #2): Phai ve S0 va giu M=0010" severity error;

        -- Nhet 5k lan 3 (M: 2 -> 3 = 15k -> du tien!)
        wait until falling_edge(CLK);
        C5 <= '1';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "01" and S1 = '1' and M = "0011" and G_out = '1' and THUA_5K = '0')
            report "FAIL Test 2 (5k #3): Phai o S1, M=0011, G=1, THUA_5K=0" severity error;

        wait until falling_edge(CLK);
        C5 <= '0';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "10" and S2 = '1' and THUA_5K = '0')
            report "FAIL Test 2 (Nha hang): Phai sang S2, THUA_5K=0" severity error;

        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "11" and S3 = '1' and M = "0000")
            report "FAIL Test 2 (Xoa M): Phai sang S3 va xoa M=0000" severity error;

        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1')
            report "FAIL Test 2 (Ve cho): Phai ve S0" severity error;

        -- ====================================================================
        -- TEST 3: Nhet 10k + 10k = 20k (Nha hang + tra thua 5k)
        -- ====================================================================
        -- Nhet 10k lan 1 (M: 0 -> 2)
        wait until falling_edge(CLK);
        C10 <= '1';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "01" and S1 = '1' and M = "0010" and G_out = '0')
            report "FAIL Test 3 (10k #1): Phai o S1, M=0010, G=0" severity error;

        wait until falling_edge(CLK);
        C10 <= '0';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1' and M = "0010")
            report "FAIL Test 3 (10k #1): Phai ve S0 va giu M=0010" severity error;

        -- Nhet 10k lan 2 (M: 2 -> 4 = 20k -> du + thua 5k!)
        wait until falling_edge(CLK);
        C10 <= '1';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "01" and S1 = '1' and M = "0100" and G_out = '1' and THUA_5K = '1')
            report "FAIL Test 3 (10k #2): Phai o S1, M=0100, G=1, THUA_5K=1" severity error;

        wait until falling_edge(CLK);
        C10 <= '0';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "10" and S2 = '1' and THUA_5K = '1')
            report "FAIL Test 3 (Nha hang + Thua 5k): Phai o S2 va THUA_5K=1" severity error;

        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "11" and S3 = '1' and M = "0000" and THUA_5K = '0')
            report "FAIL Test 3 (Xoa M): Phai sang S3, xoa M=0000" severity error;

        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1')
            report "FAIL Test 3 (Ve cho): Phai ve S0" severity error;

        -- ====================================================================
        -- TEST 4: Nhet 10k roi bam CANCEL (Huy giao dich)
        -- ====================================================================
        wait until falling_edge(CLK);
        C10 <= '1';
        wait until rising_edge(CLK);
        wait until falling_edge(CLK);
        C10 <= '0';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1' and M = "0010")
            report "FAIL Test 4 (Truoc huy): Phai o S0 voi M=0010" severity error;

        -- Bam CANCEL o S0
        wait until falling_edge(CLK);
        CANCEL <= '1';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "11" and S3 = '1' and M = "0000")
            report "FAIL Test 4 (Huy): Phai nhay thang sang S3 va xoa M=0000" severity error;

        wait until falling_edge(CLK);
        CANCEL <= '0';
        wait until rising_edge(CLK);
        wait for 10 ns;
        assert (Q = "00" and S0 = '1')
            report "FAIL Test 4 (Sau huy): Phai ve S0" severity error;

        report "ALL 4 TESTS PASSED! May ban hang tu dong VHDL hoat dong chinh xac." severity note;
        sim_done <= true;
        wait;
    end process;

end behavior;
