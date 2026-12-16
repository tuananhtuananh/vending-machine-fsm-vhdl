-- ============================================================================
-- Ten file : vending_machine.vhd
-- Mo ta    : May ban hang tu dong hoan chinh (FSM 4 trang thai + Khoi du lieu)
--            Tuong duong 100% mach 7 IC (74HC74, 74HC153, 74HC139,
--            74HC173, 74HC283, 74HC85, 74HC32)
-- Quy uoc  : 1 don vi = 5.000d
--            - C5 = '1'     : nhet xu 5k (+1)
--            - C10 = '1'    : nhet xu 10k (+2)
--            - CANCEL = '1' : huy giao dich
--            - Gia san pham : 15k (M = 3 = "0011")
--            - Tra thua 5k  : khi M = 4 = "0100" (20k) -> THUA_5K = '1'
--            - RSTn = '0'   : Reset bat dong bo ep ve S3 de xoa M = "0000"
-- Chuan    : Tuong thich VHDL-93 va VHDL-2008
-- ============================================================================

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vending_machine is
    port (
        CLK     : in  std_logic;                      -- Xung nhip (suon len)
        RSTn    : in  std_logic;                      -- Reset tich cuc muc thap ('0' -> S3)
        C5      : in  std_logic;                      -- Nhet xu 5.000d (+1)
        C10     : in  std_logic;                      -- Nhet xu 10.000d (+2)
        CANCEL  : in  std_logic;                      -- Nut huy giao dich
        Q       : out std_logic_vector(1 downto 0);   -- 2 bit trang thai (Q1 & Q0)
        S0      : out std_logic;                      -- S0 (00): Cho / Nhan xu
        S1      : out std_logic;                      -- S1 (01): Kiem tra du tien
        S2      : out std_logic;                      -- S2 (10): Nha hang
        S3      : out std_logic;                      -- S3 (11): Tra thua / Xoa M
        M       : out std_logic_vector(3 downto 0);   -- Thanh ghi tien 4-bit (don vi 5k)
        G_out   : out std_logic;                      -- '1' khi M >= 3 (du >= 15k)
        THUA_5K : out std_logic                       -- '1' khi M > 3 (du 20k, tra thua 5k)
    );
end vending_machine;

architecture RTL of vending_machine is
    -- Tin hieu trang thai FSM (tuong duong 74HC74 + 74HC139)
    signal Q_reg  : std_logic_vector(1 downto 0) := "11";
    signal D_next : std_logic_vector(1 downto 0);
    signal S0_int : std_logic;
    signal S1_int : std_logic;
    signal S2_int : std_logic;
    signal S3_int : std_logic;

    -- Tin hieu khoi du lieu (tuong duong 74HC173 + 74HC283 + 74HC85 + 74HC32)
    signal M_reg  : unsigned(3 downto 0) := (others => '0');
    signal V_coin : unsigned(3 downto 0);
    signal SUM    : unsigned(3 downto 0);
    signal GT     : std_logic;
    signal EQ     : std_logic;
    signal G      : std_logic;
    signal ECN    : std_logic;
    signal EX     : std_logic;
begin

    -- ========================================================================
    -- 1. KHOI LOGIC TO HOP DAU VAO (tuong duong U7: 74HC32)
    -- ========================================================================
    ECN <= CANCEL;
    EX  <= C5 or C10 or CANCEL;

    -- ========================================================================
    -- 2. BO CONG XU (tuong duong U5: 74HC283)
    --    C5 = +1 (bit 0), C10 = +2 (bit 1)
    -- ========================================================================
    V_coin <= "00" & C10 & C5;
    SUM    <= M_reg + V_coin;

    -- ========================================================================
    -- 3. BO SO SANH GIA 15K (tuong duong U6: 74HC85, so sanh M voi 3 = "0011")
    -- ========================================================================
    GT <= '1' when M_reg > to_unsigned(3, 4) else '0';
    EQ <= '1' when M_reg = to_unsigned(3, 4) else '0';
    G  <= GT or EQ;

    -- ========================================================================
    -- 4. BO CHON TRANG THAI KE (tuong duong U2: 74HC153 Dual 4-to-1 MUX)
    -- ========================================================================
    process(Q_reg, ECN, EX, G)
    begin
        case Q_reg is
            when "00" =>   -- S0: Cho
                D_next <= ECN & EX;
            when "01" =>   -- S1: Kiem tra G
                D_next <= G & '0';
            when "10" =>   -- S2: Nha hang -> luon sang S3
                D_next <= "11";
            when "11" =>   -- S3: Tra thua / Xoa M -> luon ve S0
                D_next <= "00";
            when others =>
                D_next <= "11";
        end case;
    end process;

    -- ========================================================================
    -- 5. THANH GHI TRANG THAI FSM (tuong duong U1: 74HC74)
    --    RSTn = '0' tac dong bat dong bo vao chan S̄ -> ep Q1 Q0 = "11" (S3)
    -- ========================================================================
    process(CLK, RSTn)
    begin
        if RSTn = '0' then
            Q_reg <= "11";
        elsif rising_edge(CLK) then
            Q_reg <= D_next;
        end if;
    end process;

    -- ========================================================================
    -- 6. GIAI MA 4 TRANG THAI MOORE (tuong duong U3: 74HC139)
    -- ========================================================================
    S0_int <= '1' when Q_reg = "00" else '0';
    S1_int <= '1' when Q_reg = "01" else '0';
    S2_int <= '1' when Q_reg = "10" else '0';
    S3_int <= '1' when Q_reg = "11" else '0';

    -- ========================================================================
    -- 7. THANH GHI TIEN 4-BIT M (tuong duong U4: 74HC173)
    --    - Xoa M = "0000" bat dong bo khi S3 = '1' (CLR = S3)
    --    - Chi nap SUM vao M tai suon len CLK khi dang o S0 (G1̄ = nS0 = 0)
    -- ========================================================================
    process(CLK, S3_int)
    begin
        if S3_int = '1' then
            M_reg <= (others => '0');
        elsif rising_edge(CLK) then
            if S0_int = '1' then
                M_reg <= SUM;
            end if;
        end if;
    end process;

    -- ========================================================================
    -- 8. GAN TIN HIEU NGO RA
    -- ========================================================================
    Q       <= Q_reg;
    S0      <= S0_int;
    S1      <= S1_int;
    S2      <= S2_int;
    S3      <= S3_int;
    M       <= std_logic_vector(M_reg);
    G_out   <= G;
    THUA_5K <= GT;

end RTL;
