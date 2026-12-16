# Thiết Kế Trọn Bộ Máy Bán Hàng Tự Động: FSM 3 IC + Khối Dữ Liệu 4 IC (Tổng 7 IC)

Tài liệu này hướng dẫn đầy đủ cách thiết kế, vẽ trên Proteus, kiểm thử và hàn mạch thật cho **máy bán hàng tự động hoàn chỉnh** bằng cách ghép:
- **Khối FSM bản rút gọn 3 IC** (`74HC74` + `74HC153` + `74HC139` — thay thế bản 4 IC cổng cơ bản trước đó).
- **Khối Dữ liệu (Datapath) 4 IC** (`74HC173` + `74HC283` + `74HC85` + `74HC32` — lưu tiền đã nhét `M`, cộng xu `5k / 10k`, so sánh giá `15k` và báo trả tiền thừa `5k`).

---

## 1. Quy ước bài toán & Sơ đồ khối tổng thể

### 1.1. Quy ước đơn vị tiền tệ (4-bit nhị phân)
Để mạch gọn nhất và chỉ dùng 4 bit (`M3 M2 M1 M0`), ta quy ước **1 đơn vị = 5.000đ**:

| Đại lượng | Giá trị thực | Mã nhị phân 4-bit (`bit3..bit0`) | Ghi chú |
| :--- | :---: | :---: | :--- |
| **Xu 5k (`C5`)** | 5.000đ | `+0001` (`+1`) | Đưa vào ngõ `B0` của bộ cộng |
| **Xu 10k (`C10`)** | 10.000đ | `+0010` (`+2`) | Đưa vào ngõ `B1` của bộ cộng |
| **Giá sản phẩm** | **15.000đ** | **`0011` (`3`)** | Cố định ở ngõ `B` của `74HC85` |
| **Đủ tiền vừa khít** | 15.000đ | `M = 0011` (`3`) | `EQ = 1` → `G = 1` (nhả hàng, không thừa) |
| **Dư tiền (trả thừa 5k)** | 20.000đ | `M = 0100` (`4`) | `GT = 1` → `G = 1` (nhả hàng + sáng đèn **`THUA_5K`**) |

> **Lưu ý thao tác nhét xu:** Tại một nhịp `CLK` ở trạng thái chờ `S0`, chỉ bật **1 trong 3 nút** (`C5`, `C10`, hoặc `CANCEL`), rồi tắt về `0` sau khi đã kích xung `CLK`.

### 1.2. Sơ đồ khối toàn hệ thống (7 IC)

```text
  [C5] [C10] [CANCEL]
    |    |      |
    v    v      +-------------------------------> ECN
  +-------------+                                  |
  |  U7: 74HC32 |---> EX -----------------------+  |
  |  (3 cổng OR)|                               |  |
  +-------------+                               v  v
         ^        +-------+    SUM[3:0]    +------------+   M[3:0]   +-----------+
         |   G <--| U6:   |<---------------| U4: 74HC173|----------->| U5:       |
         |        |74HC85 | (so sánh M>=3) | Thanh ghi M|            | 74HC283   |
         |        +-------+                +------------+            | Cộng M+Xu |
         |            |                      ^   ^    ^              +-----------+
         |            v (GT=1 nếu M=20k)     |   |    |                ^      ^
         |        [LED THUA_5K]       nS0 ---+   |    +-- S3 (CLR)    [C5]   [C10]
         |                           (Load)      |
         |    +----------------------------------+ (CLK)
         |    |
         v    v
  +-------------+   Q1, Q0   +--------------+   nS0..nS3 (tích cực 0)  +-----------+
  | U2: 74HC153 |<-----------|  U1: 74HC74  |------------------------->|U3: 74HC139|
  | (Dual MUX   |--- D1,D0 ->| (2 FF D)     |  Q1, Q0                  | Giải mã   |
  |  4-sang-1)  |            | RSTn -> S̄    |                          | & đảo S3  |
  +-------------+            +--------------+                          +-----------+
                                                                        |  |  |  |
                                                                       S0 S1 S2 S3
```

---

## 2. Chi tiết Khối FSM bản 3 IC (`U1`, `U2`, `U3`)

### Vì sao gọn hơn bản 4 IC?
- **`U2` (`74HC153` — Dual 4-to-1 MUX)** thay thế toàn bộ 2 IC cổng logic tổ hợp tạo `D1, D0`: chọn trực tiếp giá trị `D1, D0` theo 2 chân chọn `S1 = Q1, S0 = Q0`:
  - `Q1 Q0 = 00 (S0)`: `D1 = ECN`, `D0 = EX`
  - `Q1 Q0 = 01 (S1)`: `D1 = G`, `D0 = 0`
  - `Q1 Q0 = 10 (S2)`: `D1 = 1`, `D0 = 1`
  - `Q1 Q0 = 11 (S3)`: `D1 = 0`, `D0 = 0`
- **`U3` (`74HC139` — Dual 2-to-4 Decoder, tích cực mức thấp)** giải mã `Q1, Q0` ra 4 trạng thái `nS0..nS3`. **Mẹo hay:** nửa thứ 2 của `74HC139` được tận dụng làm **cổng NOT đảo `nS3 → S3` (mức cao)** cấp thẳng cho chân xóa `CLR` của thanh ghi `74HC173`, giúp **không tốn thêm IC `74HC04`**.

### Bảng đấu chân Khối FSM (3 IC)

| IC | Chân | Tên chân | Nối tới | Ghi chú |
| :--- | :---: | :--- | :--- | :--- |
| **`U1:A` (`74HC74`)** | 1 | `R̄` (Reset) | **`VCC`** | Giữ mức 1 |
| `U1:A` | 2 | `D` | **`D1`** | Từ chân 7 của `U2` |
| `U1:A` | 3 | `CLK` | **`CLK`** | Xung nhịp |
| `U1:A` | 4 | `S̄` (Set) | **`RSTn`** | `0` = Reset vào `S3` |
| `U1:A` | 5 | `Q` | **`Q1`** | Bit trạng thái cao |
| `U1:A` | 6 | `Q̄` | *(bỏ trống)* | `NC` |
| **`U1:B` (`74HC74`)** | 13 | `R̄` (Reset) | **`VCC`** | Giữ mức 1 |
| `U1:B` | 12 | `D` | **`D0`** | Từ chân 9 của `U2` |
| `U1:B` | 11 | `CLK` | **`CLK`** | Xung nhịp |
| `U1:B` | 10 | `S̄` (Set) | **`RSTn`** | `0` = Reset vào `S3` |
| `U1:B` | 9 | `Q` | **`Q0`** | Bit trạng thái thấp |
| `U1:B` | 8 | `Q̄` | *(bỏ trống)* | `NC` |
| `U1` (nguồn) | 14 / 7 | `VCC` / `GND` | **`+5V`** / **`GND`** | |
| **`U2` (`74HC153`)** | 1 | `1Ḡ` (Enable 1) | **`GND`** | Luôn bật MUX 1 |
| `U2` | 2 | `B` (Select S1) | **`Q1`** | Bit chọn cao |
| `U2` | 14 | `A` (Select S0) | **`Q0`** | Bit chọn thấp |
| `U2` | 6 | `1C0` | **`ECN`** | Kịch bản ở `S0` |
| `U2` | 5 | `1C1` | **`G`** | Kịch bản ở `S1` |
| `U2` | 4 | `1C2` | **`VCC`** | Từ `S2` → `D1=1` |
| `U2` | 3 | `1C3` | **`GND`** | Từ `S3` → `D1=0` |
| `U2` | 7 | `1Y` | **`D1`** | Ngõ ra `D1` |
| `U2` | 15 | `2Ḡ` (Enable 2) | **`GND`** | Luôn bật MUX 2 |
| `U2` | 10 | `2C0` | **`EX`** | Kịch bản ở `S0` |
| `U2` | 11 | `2C1` | **`GND`** | Từ `S1` → `D0=0` |
| `U2` | 12 | `2C2` | **`VCC`** | Từ `S2` → `D0=1` |
| `U2` | 13 | `2C3` | **`GND`** | Từ `S3` → `D0=0` |
| `U2` | 9 | `2Y` | **`D0`** | Ngõ ra `D0` |
| `U2` (nguồn) | 16 / 8 | `VCC` / `GND` | **`+5V`** / **`GND`** | |
| **`U3` (`74HC139` - Nửa 1)** | 1 | `1Ḡ` | **`GND`** | Luôn bật bộ giải mã 1 |
| `U3` | 2 | `1A` (LSB) | **`Q0`** | Bit thấp |
| `U3` | 3 | `1B` (MSB) | **`Q1`** | Bit cao |
| `U3` | 4 | `1Y0` | **`nS0`** | `= 0` khi ở `S0` |
| `U3` | 5 | `1Y1` | **`nS1`** | `= 0` khi ở `S1` |
| `U3` | 6 | `1Y2` | **`nS2`** | `= 0` khi ở `S2` (Nhả hàng) |
| `U3` | 7 | `1Y3` | **`nS3`** | `= 0` khi ở `S3` |
| **`U3` (`74HC139` - Nửa 2)** | 15 | `2Ḡ` | **`GND`** | Dùng làm cổng NOT cho `nS3` |
| `U3` | 14 | `2A` | **`nS3`** | Nối từ chân 7 của `U3` |
| `U3` | 13 | `2B` | **`GND`** | Cố định mức 0 |
| `U3` | 11 | `2Y1` | **`S3`** | **`= 1` khi ở `S3`** (nối vào `CLR` của `U4`) |
| `U3` | 12, 10, 9 | `2Y0, 2Y2, 2Y3` | *(bỏ trống)* | `NC` |
| `U3` (nguồn) | 16 / 8 | `VCC` / `GND` | **`+5V`** / **`GND`** | |

> **Cách đấu 4 đèn LED báo trạng thái cho `74HC139` (tích cực mức `0`):**
> Nối **`+5V → Trở 330Ω → Anốt (+) LED → Catốt (-) LED → chân nS0 / nS1 / nS2 / nS3`**. Khi ở trạng thái nào, chân tương ứng xuống `0V` kéo dòng làm đèn đó sáng rực!

---

## 3. Chi tiết Khối Dữ Liệu 4 IC (`U4`, `U5`, `U6`, `U7`)

### Nguyên lý phối hợp nhịp nhàng với FSM
1. **Khi ở `S0` (`nS0 = 0`):** Thanh ghi `U4 (74HC173)` được mở khóa nạp (`G1̄ = nS0 = 0`). Khi bạn bật `C5 = 1` (hoặc `C10 = 1`) và kích 1 xung `CLK`:
   - `U1` chuyển sang `S1`.
   - Đồng thời `U4` chốt giá trị `SUM = M + Xu` từ bộ cộng `U5` vào `M`.
2. **Khi ở `S1` (`nS0 = 1`):** Thanh ghi `U4` **khóa nạp (`G1̄ = 1`)** nên giữ nguyên số tiền `M` hiện có. Bộ so sánh `U6 (74HC85)` so `M` với `3 (15k)`:
   - Nếu `M < 3`: `G = 0` → xung `CLK` tiếp theo FSM quay về `S0` chờ thêm xu (tiền `M` vẫn được giữ nguyên!).
   - Nếu `M ≥ 3`: `G = 1` → xung `CLK` tiếp theo FSM sang `S2` (Nhả hàng). Nếu `M = 4 (20k)`, chân `GT` lên `1` báo trả tiền thừa `5k`.
3. **Khi ở `S2` (`nS0 = 1`):** `U4` tiếp tục giữ `M` để hiển thị/báo trả thừa trong lúc nhả hàng, rồi xung `CLK` tiếp theo tự sang `S3`.
4. **Khi ở `S3` (hoặc khi nhấn `RSTn = 0`):** Chân `S3 = 1` đưa vào `CLR` (chân 15 của `U4`) **xóa ngay lập tức `M = 0000`**, sẵn sàng cho giao dịch kế tiếp!

### Bảng đấu chân Khối Dữ Liệu (4 IC)

| IC | Chân | Tên chân | Nối tới | Ghi chú |
| :--- | :---: | :--- | :--- | :--- |
| **`U4` (`74HC173`)** | 1, 2 | `OE1̄, OE2̄` | **`GND`** | Luôn xuất ngõ ra `M3..M0` |
| `U4` | 3, 4, 5, 6 | `1Q, 2Q, 3Q, 4Q` | **`M0, M1, M2, M3`** | Giá trị tiền hiện tại |
| `U4` | 7 | `CLK` | **`CLK`** | Chung xung nhịp hệ thống |
| `U4` | 9 | `G1̄` (Data Enable 1) | **`nS0`** | Chỉ nạp tiền khi đang ở `S0` |
| `U4` | 10 | `G2̄` (Data Enable 2) | **`GND`** | |
| `U4` | 14, 13, 12, 11 | `1D, 2D, 3D, 4D` | **`SUM0, SUM1, SUM2, SUM3`** | Ngõ ra từ bộ cộng `U5` |
| `U4` | 15 | `CLR` (Clear, mức `1`) | **`S3`** | Nối chân 11 của `U3` (xóa `M=0` ở `S3`) |
| `U4` (nguồn) | 16 / 8 | `VCC` / `GND` | **`+5V`** / **`GND`** | |
| **`U5` (`74HC283`)** | 5, 3, 14, 12 | `A1, A2, A3, A4` | **`M0, M1, M2, M3`** | Số hạng A = tiền hiện tại |
| `U5` | 6 | `B1` (bit 0) | **`C5`** | `+1` khi nhét xu 5k |
| `U5` | 2 | `B2` (bit 1) | **`C10`** | `+2` khi nhét xu 10k |
| `U5` | 15, 11 | `B3, B4` (bit 2, 3) | **`GND`** | |
| `U5` | 7 | `C0` (Carry In) | **`GND`** | |
| `U5` | 4, 1, 13, 10 | `Σ1, Σ2, Σ3, Σ4` | **`SUM0, SUM1, SUM2, SUM3`** | Tổng `M + Xu` |
| `U5` | 9 | `C4` (Carry Out) | *(bỏ trống)* | `NC` |
| `U5` (nguồn) | 16 / 8 | `VCC` / `GND` | **`+5V`** / **`GND`** | |
| **`U6` (`74HC85`)** | 10, 12, 13, 15 | `A0, A1, A2, A3` | **`M0, M1, M2, M3`** | Giá trị `M` cần so sánh |
| `U6` | 9, 11 | `B0, B1` | **`VCC`** | Bit 0=1, Bit 1=1 |
| `U6` | 14, 1 | `B2, B3` | **`GND`** | Bit 2=0, Bit 3=0 → **`B = 0011 (3 = 15k)`** |
| `U6` | 2, 4 | `I(A<B), I(A>B)` | **`GND`** | Bắt buộc nối `GND` |
| `U6` | 3 | `I(A=B)` | **`VCC`** | **Bắt buộc nối `VCC`** để tầng so sánh chạy đúng |
| `U6` | 5 | `O(A>B)` | **`GT`** | `= 1` khi `M > 15k` (nối LED **`THUA_5K`**) |
| `U6` | 6 | `O(A=B)` | **`EQ`** | `= 1` khi `M = 15k` |
| `U6` | 7 | `O(A<B)` | *(bỏ trống)* | `NC` |
| `U6` (nguồn) | 16 / 8 | `VCC` / `GND` | **`+5V`** / **`GND`** | |
| **`U7:A` (`74HC32`)** | 1, 2 → 3 | `A, B → Y` | **`C5, C10 → C_ANY`** | Có xu được nhét |
| **`U7:B` (`74HC32`)** | 4, 5 → 6 | `A, B → Y` | **`C_ANY, CANCEL → EX`** | Tạo tín hiệu `EX` |
| **`U7:C` (`74HC32`)** | 9, 10 → 8 | `A, B → Y` | **`GT, EQ → G`** | `G = 1` khi `M ≥ 3` (`15k`) |
| **`U7:D` (`74HC32`)** | 12, 13 → 11 | `A, B → Y` | **`12=GND, 13=GND`** | `11=NC` (không để hở chân CMOS) |
| **Nối thẳng** | — | — | **`CANCEL → ECN`** | Dây nối trực tiếp (hoặc cùng nhãn `ECN`/`CANCEL`) |
| `U7` (nguồn) | 14 / 7 | `VCC` / `GND` | **`+5V`** / **`GND`** | |

---

## 4. Hướng dẫn dựng mạch nhanh trên Proteus

1. **Tạo file mới:** Vào Proteus → `File → New Project` (lưu trong `D:\HUST\Dien_tu_so\Proteus\`, ví dụ tên `VendingMachine_Full.pdsprj`).
2. **Tìm & lấy đủ 9 linh kiện** trong thư viện (bấm phím `P`):
   - IC: `74HC74`, `74HC153`, `74HC139`, `74HC173`, `74HC283`, `74HC85`, `74HC32`
   - Công cụ test: `LOGICSTATE` (5 cái), `LOGICPROBE` (hoặc `LOGICPROBE (BIG)` — 9 cái)
3. **Đặt 5 `LOGICSTATE` ngõ vào** (mặc định đều `0`, riêng `RSTn = 1`):
   - `C5`, `C10`, `CANCEL` (nhớ **nối luôn nhãn `ECN` vào chân `CANCEL`** — hoặc nối 1 đoạn dây từ `CANCEL` sang chân `1C0` của `U2` và chân 5 của `U7:B`), `RSTn`, `CLK`.
4. **Đặt 9 `LOGICPROBE` đầu ra để quan sát:**
   - 4 đèn trạng thái: `nS0`, `nS1`, `nS2`, `nS3` *(nhớ: hiện **`0`** là đang ở trạng thái đó, `nS2 = 0` là đang nhả hàng)*.
   - 4 đèn số tiền `M`: xếp từ trái sang phải theo đúng thứ tự **`M3` `M2` `M1` `M0`** (để đọc thẳng số nhị phân: `0001`=5k, `0010`=10k, `0011`=15k, `0100`=20k).
   - 1 đèn báo tiền thừa: **`GT`** (`1` = đang trả thừa 5k).
5. **Mẹo tránh lỗi Proteus:** Nhãn dây không phân biệt hoa/thường — tuyệt đối dùng đúng danh sách nhãn chuẩn: `C5`, `C10`, `CANCEL`, `C_ANY`, `ECN`, `EX`, `G`, `GT`, `EQ`, `RSTn`, `CLK`, `D1`, `D0`, `Q1`, `Q0`, `nS0`, `nS1`, `nS2`, `nS3`, `S3`, `M0..M3`, `SUM0..SUM3`.

---

## 5. Kịch bản test toàn bộ máy bán hàng trên Proteus

Bấm **Play** và kiểm tra 4 luồng sau (`1 xung CLK` = bấm `CLK` `0 → 1 → 0`):

### Test 1: Reset hệ thống
- Kéo `RSTn = 0` → `nS3 = 0` (đang ở `S3`), thanh ghi `M3..M0 = 0000`, `GT = 0`.
- Trả `RSTn = 1`, kích 1 xung `CLK` → **`nS0 = 0` (`S0`)**, `M = 0000`.

### Test 2: Nhét `5k + 5k + 5k = 15k` (Đủ vừa khít)
1. Bật `C5 = 1`, kích 1 xung `CLK`, tắt `C5 = 0`:
   - Máy sang **`S1` (`nS1 = 0`)**, `M = 0001` (`5k`), `G = 0`.
2. Kích 1 xung `CLK`:
   - Vì `G = 0`, máy về **`S0` (`nS0 = 0`)**, **`M` vẫn giữ `0001` (`5k`)**.
3. Bật `C5 = 1`, kích 1 xung `CLK`, tắt `C5 = 0`:
   - Máy sang **`S1`**, `M = 0010` (`10k`), `G = 0`.
4. Kích 1 xung `CLK`:
   - Về **`S0`**, **`M` giữ `0010` (`10k`)**.
5. Bật `C5 = 1`, kích 1 xung `CLK`, tắt `C5 = 0`:
   - Máy sang **`S1`**, **`M = 0011` (`15k`)**, `EQ = 1` → **`G = 1`**, `GT = 0`.
6. Kích 1 xung `CLK`:
   - Máy sang **`S2` (`nS2 = 0` — NHẢ HÀNG)**, `GT = 0` (không trả thừa).
7. Kích 1 xung `CLK` → **`S3` (`nS3 = 0`)**, **`M` tự xóa về `0000`**.
8. Kích 1 xung `CLK` → về **`S0`**.

### Test 3: Nhét `10k + 10k = 20k` (Nhả hàng + Trả thừa 5k)
1. Ở `S0`: bật `C10 = 1`, kích 1 xung `CLK`, tắt `C10 = 0` → `S1`, `M = 0010` (`10k`), `G = 0`.
2. Kích 1 xung `CLK` → về `S0`, `M` giữ `0010`.
3. Ở `S0`: bật `C10 = 1`, kích 1 xung `CLK`, tắt `C10 = 0` → `S1`, **`M = 0100` (`20k`)**, **`GT = 1`** (`G = 1`).
4. Kích 1 xung `CLK` → **`S2` (`nS2 = 0` — NHẢ HÀNG)** đồng thời **`GT = 1` (TRẢ THỪA 5K)** sáng!
5. Kích 1 xung `CLK` → `S3`, `M` xóa về `0000`, `GT = 0`.
6. Kích 1 xung `CLK` → về `S0`.

### Test 4: Nhét `10k` rồi bấm `CANCEL` (Hủy giao dịch)
1. Nhét `C10 = 1` + 1 xung `CLK` + `1 xung CLK` nữa → đang ở `S0` với `M = 0010` (`10k`).
2. Bật `CANCEL = 1`, kích 1 xung `CLK`, tắt `CANCEL = 0` → nhảy thẳng vào **`S3` (`nS3 = 0`)**, **`M` bị xóa ngay về `0000`**.
3. Kích 1 xung `CLK` → về `S0`.

---

## 6. Danh sách mua linh kiện & Mẹo bố trí board để hàn dễ nhất

### 6.1. Bảng linh kiện trọn bộ 7 IC (mua dư +1 IC phòng lỗi)
| Linh kiện | Số lượng cần | Nên mua | Ghi chú |
| :--- | :---: | :---: | :--- |
| **`74HC74`** (DIP-14) | 1 | 2 | 2 Flip-Flop (`U1`) |
| **`74HC153`** (DIP-16) | 1 | 2 | Dual 4-to-1 MUX (`U2`) |
| **`74HC139`** (DIP-16) | 1 | 2 | Dual 2-to-4 Decoder (`U3`) |
| **`74HC173`** (DIP-16) | 1 | 2 | Thanh ghi 4-bit có Clear & Load Enable (`U4`) |
| **`74HC283`** (DIP-16) | 1 | 2 | Bộ cộng 4-bit (`U5`) |
| **`74HC85`** (DIP-16) | 1 | 2 | Bộ so sánh 4-bit (`U6`) |
| **`74HC32`** (DIP-14) | 1 | 2 | 4 cổng OR (`U7`) |
| **Đế IC 16 chân** | 5 | 6 | Cho `U2, U3, U4, U5, U6` |
| **Đế IC 14 chân** | 2 | 3 | Cho `U1, U7` |
| **Tạo xung `CLK` chống dội** | 1 bộ | 1 bộ | `1× NE555` (đế 8) + biến trở `100kΩ` + tụ `10µF` + `10nF` *(hoặc `74HC14` + nút nhấn + `10kΩ` + `100nF`)* |
| **Nút nhấn / DIP Switch** | 4 kênh | 1 DIP 4 + 1 nút | `C5, C10, CANCEL, RSTn` |
| **LED 5mm** | 9 con | 12 con | 4 LED `S0..S3` + 4 LED `M3..M0` + 1 LED `THUA_5K` |
| **Điện trở `330Ω`** | 9 con | 15 con | Hạn dòng cho 9 LED |
| **Điện trở `10kΩ`** | 4 con | 10 con | Pull-down `C5, C10, CANCEL`; Pull-up `RSTn` |
| **Tụ gốm `100nF` (`104`)** | 7 con | 10 con | Lọc nguồn sát mỗi IC |
| **Nguồn `5V` + Board đục lỗ `9×15cm`** | 1 bộ | 1 bộ | Kèm dây đồng nối mạch, thiếc, nhựa thông |

### 6.2. Mẹo sắp xếp 7 IC trên board đục lỗ để ít dây chéo nhất
Đặt thành **2 hàng ngang song song** (tất cả IC quay đầu khuyết về bên trái):
- **Hàng trên (Khối FSM):** `U1 (74HC74)` → `U2 (74HC153)` → `U3 (74HC139)` *(+ mạch clock `NE555` ở đầu hàng)*
- **Hàng dưới (Khối Dữ liệu):** `U7 (74HC32)` → `U5 (74HC283)` → `U4 (74HC173)` → `U6 (74HC85)`
- Hai đường nguồn **`+5V`** và **`GND`** chạy thẳng theo từng hàng chân trên/dưới của mỗi dãy IC, rồi nối `M3..M0` thẳng dọc từ `U4` sang `U5` và `U6` là cực kỳ gọn và dễ dò lỗi!
