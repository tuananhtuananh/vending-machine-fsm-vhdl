# Máy Bán Hàng Tự Động (Vending Machine FSM + Datapath)

Dự án thiết kế **Máy bán hàng tự động** hoàn chỉnh ở cả hai mức độ:
- **Mức phần cứng IC số họ CMOS `74HC` (Proteus 8)**: thiết kế khối điều khiển FSM và khối dữ liệu tích lũy tiền, so sánh giá, trả tiền thừa.
- **Mức mô tả phần cứng RTL bằng `VHDL` (AMD Xilinx Vivado 2026.2 / EDA Playground)**: mô phỏng dạng sóng (Waveform), kiểm thử tự động 4 kịch bản bằng Testbench và tổng hợp sơ đồ mạch RTL Schematic.

---

## Cấu trúc thư mục

| Tệp / Thư mục | Mô tả |
| :--- | :--- |
| `New Project.pdsprj` | File mô phỏng **Proteus** khối điều khiển FSM 4 IC (`74HC74`, `74HC08 ×2`, `74HC32`) |
| `VHDL/vending_machine.vhd` | Mã thiết kế **VHDL** hoàn chỉnh (FSM 4 trạng thái + Thanh ghi tiền `M` + Bộ cộng xu + Bộ so sánh `15k`) |
| `VHDL/tb_vending_machine.vhd` | **Testbench VHDL** tự động kiểm tra 4 kịch bản (`Reset`, `5k+5k+5k=15k`, `10k+10k=20k`, `Hủy`) |
| `VHDL/Huong_dan_chay_VHDL.md` | Hướng dẫn chạy mô phỏng VHDL trên EDA Playground, ModelSim, Quartus và Vivado |
| `Tai_lieu_FSM_May_ban_hang.md` / `.doc` | Tài liệu nguyên lý hoạt động, bảng trạng thái kế, bảng kích và sơ đồ thời gian của khối FSM |
| `Thiet_ke_Full_FSM_3IC_va_Datapath.md` / `.doc` | Tài liệu thiết kế trọn bộ bản rút gọn **7 IC** (`FSM 3 IC + Datapath 4 IC`), sơ đồ nối chân và BOM hàn mạch thật |

---

## Quy ước hoạt động & Máy trạng thái (FSM Moore)

Để tối ưu dùng đúng 4 bit nhị phân (`M[3:0]`), hệ thống quy ước **1 đơn vị = 5.000đ**:

- **Ngõ vào:**
  - `C5`: Nhét xu **5.000đ** (`+1`)
  - `C10`: Nhét xu **10.000đ** (`+2`)
  - `CANCEL`: Hủy giao dịch / hoàn tiền
  - `RSTn`: Reset bất đồng bộ tích cực mức thấp (`0` → ép vào `S3` để xóa thanh ghi tiền `M = 0`)
  - `CLK`: Xung nhịp kích theo **sườn lên** (`0 → 1`)
- **Giá sản phẩm & tiền thừa:**
  - Giá bán cố định = **15.000đ** (`M = 3 = 0011`)
  - Khi `M = 4 (0100 = 20.000đ)`: `THUA_5K = 1` (trả lại **5.000đ** tiền thừa trong trạng thái nhả hàng `S2`)

### 4 trạng thái hoạt động
| Trạng thái | `Q1 Q0` | Ý nghĩa | Hoạt động |
| :---: | :---: | :--- | :--- |
| **`S0`** | `00` | Chờ / Nhận xu | Mở nạp thanh ghi `M`. Khi `C5/C10=1` → sang `S1`; khi `CANCEL=1` → nhảy thẳng `S3`. |
| **`S1`** | `01` | Kiểm tra đủ tiền | Giữ `M`, đọc cờ so sánh `G` (`M >= 15k`): `G=1` → `S2`, `G=0` → quay về `S0`. |
| **`S2`** | `10` | Nhả hàng | Xuất tín hiệu nhả hàng (kèm `THUA_5K = 1` nếu `M = 20k`), xung kế → `S3`. |
| **`S3`** | `11` | Trả thừa / Xóa `M` | Xóa bất đồng bộ thanh ghi `M` về `0000`, xung kế → quay về `S0`. |

### Phương trình hàm kích (Flip-Flop D)
$$D_1 = \overline{Q_0}(Q_1 + ECN) + \overline{Q_1} \cdot Q_0 \cdot G$$
$$D_0 = \overline{Q_0}(Q_1 + EX)$$

*(Với `ECN = CANCEL`, `EX = C5 + C10 + CANCEL`, `G = (M ≥ 3)`.)*

---

## Hai phương án phần cứng IC `74HC`

1. **Khối FSM cơ bản 4 IC** (`New Project.pdsprj`):
   - `1 × 74HC74` (2 D-FF) + `2 × 74HC08` (AND) + `1 × 74HC32` (OR)
2. **Bản hoàn chỉnh rút gọn 7 IC** (`Thiet_ke_Full_FSM_3IC_va_Datapath.md`):
   - **FSM 3 IC:** `74HC74` + `74HC153` (Dual 4-to-1 MUX tạo `D1, D0`) + `74HC139` (giải mã 4 trạng thái & đảo `nS3 → S3`)
   - **Datapath 4 IC:** `74HC173` (thanh ghi tiền 4-bit) + `74HC283` (bộ cộng 4-bit) + `74HC85` (bộ so sánh 4-bit với `0011`) + `74HC32` (tạo `EX`, `G`)

---

## Hướng dẫn chạy mô phỏng VHDL

### Cách 1: Chạy trên AMD Xilinx Vivado
1. Tạo **RTL Project** với Target language là **VHDL**.
2. Add `VHDL/vending_machine.vhd` vào **Design Sources** và `VHDL/tb_vending_machine.vhd` vào **Simulation Sources**.
3. Chạy **`Run Simulation → Run Behavioral Simulation`**, nhấn **`F3` (`Run All`)** → **Tcl Console** báo `ALL 4 TESTS PASSED!`.
4. Mở **`RTL Analysis → Open Elaborated Design → Schematic`** để xem sơ đồ phần cứng tự tổng hợp.

### Cách 2: Chạy nhanh trên trình duyệt (EDA Playground)
Xem chi tiết từng bước trong [`VHDL/Huong_dan_chay_VHDL.md`](VHDL/Huong_dan_chay_VHDL.md) (sử dụng trình biên dịch `GHDL` + `EPWave`).

---

## Gợi ý bổ sung ảnh minh họa (tùy chọn)
Bạn có thể tạo thêm thư mục `images/` và thả 3 ảnh chụp (`proteus.png`, `waveform.png`, `rtl_schematic.png`) vào rồi nhúng lên đầu file `README.md` bằng cú pháp:
```markdown
![Waveform Vivado](images/waveform.png)
![RTL Schematic](images/rtl_schematic.png)
```
