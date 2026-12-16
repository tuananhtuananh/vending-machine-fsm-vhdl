# Tài liệu Kỹ thuật: Mạch Điều Khiển Máy Bán Hàng Tự Động (Khối FSM)

Tài liệu này mô tả chi tiết cấu tạo, nguyên lý hoạt động, bảng trạng thái kế, bảng trạng thái kích và sơ đồ thời gian của khối **Máy trạng thái hữu hạn (FSM)** trong file mô phỏng [New Project.pdsprj](file:///d:/HUST/Proteus/New%20Project.pdsprj).

---

## 1. Tổng quan mạch & Danh sách linh kiện

Mạch được thiết kế theo mô hình **máy trạng thái hữu hạn kiểu Moore** gồm 4 trạng thái (`S0`, `S1`, `S2`, `S3`), dùng **4 IC họ CMOS 74HC**:

| Ký hiệu | Mã IC | Chức năng | Ghi chú đấu chân thực tế (theo sơ đồ Proteus) |
| :--- | :--- | :--- | :--- |
| **`U1`** (`U1:A`, `U1:B`) | **74HC74** | 2 Flip-Flop D kích sườn lên | `U1:A` lưu bit $Q_1$: `D(2)=D1`, `CLK(3)=CLK`, `S̄(4)=RSTn`, `R̄(1)=VCC`, `Q(5)=Q1`, `Q̄(6)=nQ1`<br>`U1:B` lưu bit $Q_0$: `D(12)=D0`, `CLK(11)=CLK`, `S̄(10)=RSTn`, `R̄(13)=VCC`, `Q(9)=Q0`, `Q̄(8)=nQ0` |
| **`U2`** (`U2:A..D`) | **74HC08** | 4 cổng AND 2 ngõ vào | `U2:A (1=nQ0, 2=a → 3=b)`<br>`U2:B (4=nQ1, 5=Q0 → 6=S1)`<br>`U2:C (9=S1, 10=G → 8=G1)`<br>`U2:D (12=nQ0, 13=h → 11=D0)` |
| **`U3`** (`U3:A..C`) | **74HC08** | 4 cổng AND 2 ngõ vào (dùng 3) | `U3:A (1=nQ1, 2=nQ0 → 3=S0)`<br>`U3:B (4=Q1, 5=nQ0 → 6=S2)`<br>`U3:C (9=Q1, 10=Q0 → 8=S3)`<br>*(Cổng dư `U3:D`: khi hàn mạch thật phải nối chân `12, 13` xuống `GND`)* |
| **`U4`** (`U4:A..C`) | **74HC32** | 4 cổng OR 2 ngõ vào (dùng 3) | `U4:A (1=Q1, 2=ECN → 3=a)`<br>`U4:B (4=b, 5=G1 → 6=D1)`<br>`U4:C (9=Q1, 10=EX → 8=h)`<br>*(Cổng dư `U4:D`: khi hàn mạch thật phải nối chân `12, 13` xuống `GND`)* |

> **Lưu ý phần cứng nguồn IC:** Tất cả 4 IC đều dùng **chân 14 = `+5V (VCC)`** và **chân 7 = `GND`**.

### Ý nghĩa các tín hiệu vào / ra

| Nhóm | Tên tín hiệu | Ý nghĩa trong máy bán hàng tự động |
| :--- | :--- | :--- |
| **Ngõ vào** | `ECN` | Tín hiệu xu/tiền hợp lệ đi thẳng hoặc kết hợp hủy (khi `ECN=1, EX=0` → đủ tiền nhảy thẳng `S2`; khi `ECN=1, EX=1` → lệnh Hủy sang `S3`). |
| **Ngõ vào** | `EX` | Tín hiệu kích hoạt kiểm tra/thêm xu (khi `ECN=0, EX=1` → chuyển sang `S1` để kiểm tra điều kiện `G`). |
| **Ngõ vào** | `G` | Ngõ vào từ khối so sánh (`M ≥ Giá`): `G = 1` nghĩa là **đủ tiền**, `G = 0` nghĩa là **thiếu tiền**. |
| **Ngõ vào** | `RSTn` | Reset bất đồng bộ **tích cực mức thấp (`0`)**. Bình thường giữ `RSTn = 1`. |
| **Ngõ vào** | `CLK` | Xung nhịp đồng bộ hệ thống, tác động ở **sườn lên (`0 → 1`)**. |
| **Biến trạng thái** | `Q1, Q0` | 2 bit nhớ lưu trạng thái hiện tại của máy (`00`, `01`, `10`, `11`). |
| **Ngõ ra (Moore)** | `S0, S1, S2, S3` | 4 tín hiệu giải mã 1-trong-4 (One-Hot), tại mỗi thời điểm chỉ có đúng 1 đèn sáng (`= 1`). |

---

## 2. Nguyên lý hoạt động chi tiết

### 2.1. Hai cơ chế điều khiển cốt lõi của Flip-Flop `74HC74`

1. **Chuyển trạng thái đồng bộ theo sườn lên `CLK` (khi `RSTn = 1`):**
   - Các cổng tổ hợp (`U2`, `U3`, `U4`) liên tục tính toán giá trị tiếp theo đặt sẵn ở hai ngõ vào `D1` (của `U1:A`) và `D0` (của `U1:B`).
   - Khi `CLK` chuyển từ **`0 → 1`** (sườn lên), hai Flip-Flop đồng thời chốt giá trị đang đứng ở `D1, D0` đưa ra `Q1, Q0`.
   - Khi `CLK` ở mức `0`, mức `1` cố định, hoặc chuyển từ `1 → 0` (sườn xuống), trạng thái `Q1 Q0` **giữ nguyên không đổi**.

2. **Reset bất đồng bộ vào `S3` (`RSTn = 0`):**
   - Trong mạch này, **`RSTn`** nối vào chân **SET tích cực mức thấp (`S̄`, chân 4 và 10)** còn **`VCC`** nối vào chân **RESET tích cực mức thấp (`R̄`, chân 1 và 13)**.
   - Vì thế, bất cứ lúc nào bạn kéo **`RSTn = 0`** (không cần chờ `CLK`), cả hai Flip-Flop lập tức bị ép lên `Q1 = 1, Q0 = 1` → **trạng thái `S3 (11)`**.
   - **Mục đích thiết kế:** Tín hiệu `S3` được dùng chung để **xóa thanh ghi tiền `M` về `0`** (khi kết thúc mua hàng, khi hủy, và ngay khi bật nguồn/bấm Reset). Sau đó, bạn đưa **`RSTn = 1`** và cấp **1 xung `CLK`** để máy tự chuyển từ `S3` về trạng thái chờ **`S0 (00)`**.

### 2.2. Chức năng từng trạng thái & 4 kịch bản thực tế

- **`S0 (Q1 Q0 = 00)` — Trạng thái Chờ (Idle / Nhận xu):**
  Máy chờ người dùng thao tác (nhét xu / chọn hàng / hủy):
  - `ECN = 0, EX = 0`: Chưa có lệnh mới → **đứng yên ở `S0`**.
  - `ECN = 0, EX = 1`: Nhét xu xong, cần sang bước kiểm tra điều kiện đủ tiền → chuyển sang **`S1`**.
  - `ECN = 1, EX = 0`: Xu đưa vào đủ ngay / lệnh giao trực tiếp → nhảy thẳng sang **`S2`**.
  - `ECN = 1, EX = 1`: Người dùng bấm **Hủy giao dịch** → nhảy sang **`S3`** (hoàn tiền / xóa thanh ghi `M`).

- **`S1 (Q1 Q0 = 01)` — Trạng thái Kiểm tra (`G`):**
  Máy đọc kết quả so sánh tiền `G` tại sườn lên `CLK` kế tiếp:
  - Nếu **`G = 1`** (đủ tiền): chuyển sang **`S2`** để nhả hàng.
  - Nếu **`G = 0`** (thiếu tiền): quay về **`S0`** để nhận thêm xu (không nhả hàng).
  - *(Lưu ý: `S1` chỉ kiểm tra trong 1 nhịp `CLK`, không tự giữ ở `S1`.)*

- **`S2 (Q1 Q0 = 10)` — Trạng thái Nhả hàng:**
  Bất kể `ECN, EX, G` đang bằng gì, tại sườn lên `CLK` tiếp theo máy **luôn tự động chuyển sang `S3`**.

- **`S3 (Q1 Q0 = 11)` — Trạng thái Trả tiền thừa / Xóa thanh ghi `M`:**
  Bất kể `ECN, EX, G` đang bằng gì, tại sườn lên `CLK` tiếp theo máy **luôn tự động quay về `S0`** để sẵn sàng cho lượt mua mới.

### 2.3. Biểu đồ chuyển trạng thái

```mermaid
stateDiagram-v2
    [*] --> S3: "RSTn = 0 (bất đồng bộ)"
    S0 --> S0: "ECN=0, EX=0"
    S0 --> S1: "ECN=0, EX=1 (Kiểm tra tiền)"
    S0 --> S2: "ECN=1, EX=0 (Đủ xu thẳng)"
    S0 --> S3: "ECN=1, EX=1 (Hủy)"
    S1 --> S2: "G = 1 (Đủ tiền)"
    S1 --> S0: "G = 0 (Thiếu tiền)"
    S2 --> S3: "Luôn chuyển (CLK ↑)"
    S3 --> S0: "Luôn chuyển (CLK ↑)"
```

---

## 3. Bảng trạng thái kế (Next-State Table)

Bảng dưới đây cho biết từ trạng thái hiện tại $(Q_1 Q_0)$ và tổ hợp ngõ vào hiện có, mạch sẽ nhảy sang trạng thái nào $(Q_1^+ Q_0^+)$. Ký hiệu **`X`** là *Don't Care* (bằng `0` hay `1` kết quả vẫn như nhau).

| Điều kiện | Trạng thái hiện tại | $Q_1$ | $Q_0$ | `ECN` | `EX` | `G` | $Q_1^+$ | $Q_0^+$ | Trạng thái kế | Ngõ ra Moore (`S0 S1 S2 S3`) | Diễn giải |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **`RSTn = 0`** *(bất đồng bộ)* | Bất kỳ | X | X | X | X | X | **1** | **1** | **`S3`** | *(S3 = 1 ngay)* | Reset ép cả 2 FF lên 1 |
| `RSTn = 1`, `CLK ↑` | **`S0`** | 0 | 0 | 0 | 0 | X | **0** | **0** | **`S0`** | `1 0 0 0` | Chờ, chưa thao tác |
| `RSTn = 1`, `CLK ↑` | **`S0`** | 0 | 0 | 0 | 1 | X | **0** | **1** | **`S1`** | `1 0 0 0` | Vào bước kiểm tra `G` |
| `RSTn = 1`, `CLK ↑` | **`S0`** | 0 | 0 | 1 | 0 | X | **1** | **0** | **`S2`** | `1 0 0 0` | Nhảy thẳng nhả hàng |
| `RSTn = 1`, `CLK ↑` | **`S0`** | 0 | 0 | 1 | 1 | X | **1** | **1** | **`S3`** | `1 0 0 0` | Hủy giao dịch / xóa `M` |
| `RSTn = 1`, `CLK ↑` | **`S1`** | 0 | 1 | X | X | 0 | **0** | **0** | **`S0`** | `0 1 0 0` | Thiếu tiền → về chờ |
| `RSTn = 1`, `CLK ↑` | **`S1`** | 0 | 1 | X | X | 1 | **1** | **0** | **`S2`** | `0 1 0 0` | Đủ tiền → nhả hàng |
| `RSTn = 1`, `CLK ↑` | **`S2`** | 1 | 0 | X | X | X | **1** | **1** | **`S3`** | `0 0 1 0` | Nhả hàng xong → trả thừa/xóa `M` |
| `RSTn = 1`, `CLK ↑` | **`S3`** | 1 | 1 | X | X | X | **0** | **0** | **`S0`** | `0 0 0 1` | Hoàn tất chu trình → về chờ |

---

## 4. Bảng trạng thái kích & Phương trình logic (Excitation Table)

### 4.1. Bảng kích chuẩn của Flip-Flop D

Đặc trưng của Flip-Flop D là ngõ ra kế tiếp bằng chính giá trị đặt ở chân `D` ngay trước sườn lên `CLK`: **$Q^+ = D$**. Vì vậy:

| $Q$ (hiện tại) | $Q^+$ (mong muốn) | Giá trị cần đặt ở chân $D$ |
| :---: | :---: | :---: |
| 0 | 0 | **0** |
| 0 | 1 | **1** |
| 1 | 0 | **0** |
| 1 | 1 | **1** |

### 4.2. Bảng trạng thái kích toàn mạch (khi `RSTn = 1`)

Thay trực tiếp $D_1 = Q_1^+$ và $D_0 = Q_0^+$ từ bảng trạng thái kế:

| Trạng thái | $Q_1$ | $Q_0$ | `ECN` | `EX` | `G` | $Q_1^+$ | $Q_0^+$ | **$D_1$** | **$D_0$** |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `S0` | 0 | 0 | 0 | 0 | X | 0 | 0 | **0** | **0** |
| `S0` | 0 | 0 | 0 | 1 | X | 0 | 1 | **0** | **1** |
| `S0` | 0 | 0 | 1 | 0 | X | 1 | 0 | **1** | **0** |
| `S0` | 0 | 0 | 1 | 1 | X | 1 | 1 | **1** | **1** |
| `S1` | 0 | 1 | X | X | 0 | 0 | 0 | **0** | **0** |
| `S1` | 0 | 1 | X | X | 1 | 1 | 0 | **1** | **0** |
| `S2` | 1 | 0 | X | X | X | 1 | 1 | **1** | **1** |
| `S3` | 1 | 1 | X | X | X | 0 | 0 | **0** | **0** |

### 4.3. Phương trình rút gọn & ánh xạ lên các cổng trong Proteus

1. **Giải mã 4 trạng thái (cổng AND `U3:A..C`, `U2:B`):**
   - $S_0 = \overline{Q_1} \cdot \overline{Q_0}$ (`U3:A`)
   - $S_1 = \overline{Q_1} \cdot Q_0$ (`U2:B`)
   - $S_2 = Q_1 \cdot \overline{Q_0}$ (`U3:B`)
   - $S_3 = Q_1 \cdot Q_0$ (`U3:C`)

2. **Hàm kích `D1`:**
   - Nhìn cột $D_1 = 1$ ở bảng trên, ta có 3 trường hợp: `(Q1=0, Q0=0, ECN=1)`, `(Q1=1, Q0=0)`, và `(Q1=0, Q0=1, G=1)`.
   - Gom 2 trường hợp đầu đều có $\overline{Q_0}$:
     $$D_1 = \overline{Q_0}(Q_1 + ECN) + \overline{Q_1} \cdot Q_0 \cdot G$$
   - Tương ứng từng dây trung gian trên sơ đồ:
     - $a = Q_1 + ECN$ (`U4:A`)
     - $b = \overline{Q_0} \cdot a$ (`U2:A`)
     - $G_1 = S_1 \cdot G = \overline{Q_1} \cdot Q_0 \cdot G$ (`U2:C`)
     - $D_1 = b + G_1$ (`U4:B`)

3. **Hàm kích `D0`:**
   - Nhìn cột $D_0 = 1$ ở bảng trên, chỉ có 2 trường hợp: `(Q1=0, Q0=0, EX=1)` và `(Q1=1, Q0=0)`.
   - Đặt nhân tử chung $\overline{Q_0}$:
     $$D_0 = \overline{Q_0}(Q_1 + EX)$$
   - Tương ứng từng dây trung gian trên sơ đồ:
     - $h = Q_1 + EX$ (`U4:C`)
     - $D_0 = \overline{Q_0} \cdot h$ (`U2:D`)

---

## 5. Sơ đồ thời gian (Timing Diagram)

Sơ đồ dưới đây thể hiện đầy đủ cả **5 kịch bản** qua 11 mốc thời gian `t0` → `t10` (`▲` đánh dấu sườn lên `CLK` từ `0 → 1`):

```text
Mốc     t0     t1     t2     t3     t4     t5     t6     t7     t8     t9     t10
CLK   __|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__|‾‾‾|__
               ▲      ▲      ▲      ▲      ▲      ▲      ▲      ▲      ▲      ▲
RSTn  ‾‾\____/‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾‾
ECN   ________________________________________________________/‾‾‾‾\________/‾‾‾‾\___
EX    ______________/‾‾‾‾\________/‾‾‾‾\______________________/‾‾‾‾\_________________
G     ___________________________________/‾‾‾‾\______________________________________

Q1    __/‾‾‾‾‾‾\___________________________/‾‾‾‾‾‾‾‾‾‾‾‾‾\______/‾‾‾‾‾‾\______/‾‾‾‾‾‾
Q0    __/‾‾‾‾‾‾\______/‾‾‾‾‾‾\______/‾‾‾‾‾‾\______/‾‾‾‾‾‾\______/‾‾‾‾‾‾\_____________

State   |  S3  |  S0  |  S1  |  S0  |  S1  |  S2  |  S3  |  S0  |  S3  |  S0  |  S2
S0    _________/‾‾‾‾‾‾\______/‾‾‾‾‾‾\____________________/‾‾‾‾‾‾\______/‾‾‾‾‾‾\______
S1    ________________/‾‾‾‾‾‾\______/‾‾‾‾‾‾\_________________________________________
S2    _____________________________________/‾‾‾‾‾‾\___________________________/‾‾‾‾‾‾
S3    __/‾‾‾‾‾‾\__________________________________/‾‾‾‾‾‾\______/‾‾‾‾‾‾\_____________
```
*(Chú ý tại `t0`: `Q1` và `Q0` lên `1` ngay khi `RSTn` xuống `0`, không đợi xung `CLK`.)*

### Diễn giải chi tiết từng mốc `t0 → t10`

| Mốc | Sự kiện | Trạng thái trước | Ngõ vào lúc kích | Hàm kích trước xung (`D1, D0`) | Trạng thái sau | Ý nghĩa |
| :-: | :--- | :---: | :--- | :---: | :---: | :--- |
| **`t0`** | `RSTn = 0` | Bất kỳ | `RSTn = 0` | *(Set bất đồng bộ)* | **`S3 (11)`** | Reset mạch, ép vào `S3` để xóa `M` |
| **`t1`** | `CLK ↑` | `S3 (11)` | `RSTn=1, ECN=0, EX=0, G=0` | `D1=0, D0=0` | **`S0 (00)`** | Thoát `S3`, về trạng thái chờ |
| **`t2`** | `CLK ↑` | `S0 (00)` | `ECN=0, EX=1, G=0` | `D1=0, D0=1` | **`S1 (01)`** | Nhét xu → chuyển sang kiểm tra `G` |
| **`t3`** | `CLK ↑` | `S1 (01)` | `ECN=0, EX=0, G=0` | `D1=0, D0=0` | **`S0 (00)`** | **Thiếu tiền (`G=0`)** → quay về chờ |
| **`t4`** | `CLK ↑` | `S0 (00)` | `ECN=0, EX=1, G=0` | `D1=0, D0=1` | **`S1 (01)`** | Nhét thêm xu → kiểm tra lại `G` |
| **`t5`** | `CLK ↑` | `S1 (01)` | `ECN=0, EX=0, G=1` | `D1=1, D0=0` | **`S2 (10)`** | **Đủ tiền (`G=1`)** → nhả hàng |
| **`t6`** | `CLK ↑` | `S2 (10)` | `G=1` (X) | `D1=1, D0=1` | **`S3 (11)`** | Nhả hàng xong → trả thừa / xóa `M` |
| **`t7`** | `CLK ↑` | `S3 (11)` | `ECN=0, EX=0, G=0` | `D1=0, D0=0` | **`S0 (00)`** | Kết thúc giao dịch, về chờ |
| **`t8`** | `CLK ↑` | `S0 (00)` | `ECN=1, EX=1, G=0` | `D1=1, D0=1` | **`S3 (11)`** | **Hủy giao dịch** → nhảy vào `S3` hoàn tiền |
| **`t9`** | `CLK ↑` | `S3 (11)` | `ECN=0, EX=0, G=0` | `D1=0, D0=0` | **`S0 (00)`** | Hoàn tất hủy, về chờ |
| **`t10`** | `CLK ↑` | `S0 (00)` | `ECN=1, EX=0, G=0` | `D1=1, D0=0` | **`S2 (10)`** | Nhét đủ xu trực tiếp → nhảy thẳng nhả hàng |

---

## 6. Kiểm thử nhanh trên Proteus & Lưu ý khi hàn mạch thật

### Cách bấm kiểm tra nhanh trên Proteus
1. Mở [New Project.pdsprj](file:///d:/HUST/Proteus/New%20Project.pdsprj) và bấm **Play** (góc dưới trái).
2. Nhớ quy tắc **1 xung `CLK` = bấm ô `CLK` từ `0 → 1` rồi bấm lại `1 → 0`** (mạch chỉ đổi trạng thái ngay lúc `CLK` lên `1`).
3. Thử lần lượt:
   - `RSTn = 0` → `S3` sáng ngay; trả `RSTn = 1` + 1 xung `CLK` → `S0` sáng.
   - Bật `EX = 1`, 1 xung `CLK` → `S1`; tắt `EX = 0`, bật `G = 1`, 1 xung → `S2`; 1 xung nữa → `S3`; 1 xung nữa → `S0`.
   - Từ `S0`: bật `EX = 1`, 1 xung → `S1`; tắt `EX = 0`, giữ `G = 0`, 1 xung → về thẳng `S0`.

### 5 lưu ý sống còn khi hàn mạch thật (`74HC`)
1. **Chống dội nút nhấn `CLK`**: không nối nút nhấn cơ trực tiếp vào chân `CLK` (chân 3, 11 của `74HC74`) — hãy tạo xung bằng `NE555` (~1 Hz) hoặc qua mạch RC (`10kΩ + 100nF`) + Schmitt Trigger `74HC14`.
2. **Cấp nguồn & tụ lọc**: nối đủ chân `14 (+5V)` và `7 (GND)` cho cả 4 IC, kèm **4 tụ gốm `100nF (104)`** hàn sát chân 7–14 của từng IC.
3. **Nối `GND` các ngõ vào cổng dư**: chân `12, 13` của `U3 (74HC08)` và chân `12, 13` của `U4 (74HC32)` nối xuống `GND` để không bị nhiễu CMOS.
4. **Trở kéo cho công tắc vào**: trở kéo xuống `10kΩ` cho `ECN, EX, G`; trở kéo lên `10kΩ` cho `RSTn` (nút nhấn Reset kéo xuống `GND`).
5. **Trở hạn dòng LED**: mỗi ngõ ra `S0..S3` đi qua điện trở **`220Ω–330Ω`** rồi vào LED để tránh quá dòng và không làm tụt áp tín hiệu `S1` hồi tiếp về `U2:C`.
