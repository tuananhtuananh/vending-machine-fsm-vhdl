# Hướng Dẫn Dùng & Mô Phỏng VHDL Cho Máy Bán Hàng Tự Động

Trong thư mục `VHDL` này có sẵn 2 file code tương đương **100% từng xung clock** với mạch 7 IC (`FSM 3 IC + Datapath 4 IC`):
- [vending_machine.vhd](file:///d:/HUST/Dien_tu_so/Proteus/VHDL/vending_machine.vhd) — **File thiết kế chính (RTL)**: mô tả toàn bộ 4 trạng thái `S0..S3`, thanh ghi tiền `M`, bộ cộng xu `5k/10k` và bộ so sánh `15k`.
- [tb_vending_machine.vhd](file:///d:/HUST/Dien_tu_so/Proteus/VHDL/tb_vending_machine.vhd) — **File Testbench**: tự động tạo xung `CLK` và tự chạy kiểm tra cả **4 kịch bản** (Reset, `5k+5k+5k=15k`, `10k+10k=20k` trả thừa 5k, và Hủy `CANCEL`).

---

## Cách 1: Chạy trực tiếp trên web (NHANH NHẤT, không cần cài phần mềm!)

Dùng trang **EDA Playground** miễn phí (chạy trình biên dịch GHDL trực tiếp trên trình duyệt và xuất ngay sơ đồ thời gian đẹp để chụp dán vào báo cáo):

1. Mở trình duyệt và vào trang: `https://www.edaplayground.com` *(đăng nhập nhanh bằng Google nếu cần chạy mô phỏng)*.
2. **Cấu hình cột bên trái** (chỉnh đúng 4 dòng sau):
   - **Testbench + Design**: chọn **`VHDL`**
   - **Top entity**: gõ chính xác **`tb_vending_machine`**
   - **Tools & Simulators**: chọn **`GHDL 0.37`** (hoặc phiên bản GHDL mới nhất có sẵn)
   - Tick vào ô **`Open EPWave after run`** *(rất quan trọng — để tự bật cửa sổ xem dạng sóng)*
3. **Copy code dán vào 2 ô bên phải:**
   - Ô bên phải (**Design**): copy toàn bộ nội dung file [vending_machine.vhd](file:///d:/HUST/Dien_tu_so/Proteus/VHDL/vending_machine.vhd) dán vào.
   - Ô bên trái (**Testbench**): copy toàn bộ nội dung file [tb_vending_machine.vhd](file:///d:/HUST/Dien_tu_so/Proteus/VHDL/tb_vending_machine.vhd) dán vào.
4. Bấm nút **`Run`** ở góc trên bên trái.
5. **Kết quả:**
   - Ở khung log phía dưới sẽ hiện dòng: `ALL 4 TESTS PASSED! May ban hang tu dong VHDL hoat dong chinh xac.`
   - Cửa sổ **EPWave** tự mở ra với đầy đủ các đường sóng `CLK`, `RSTn`, `C5`, `C10`, `CANCEL`, `Q`, `S0..S3`, `M`, `G_out`, `THUA_5K`!

> **Mẹo chụp ảnh cho báo cáo:** Trong EPWave, bấm chuột phải vào tín hiệu `M[3:0]` → chọn **Radix → Unsigned / Decimal** để nó hiện thẳng số tiền `0, 1, 2, 3, 4` (`0đ, 5k, 10k, 15k, 20k`) cực kỳ dễ nhìn!

---

## Cách 2: Chạy bằng ModelSim / QuestaSim (nếu máy bạn đã cài)

1. Mở ModelSim → `File → New → Project...`, đặt tên dự án và chọn thư mục `D:\HUST\Dien_tu_so\Proteus\VHDL`.
2. Chọn **Add Existing File** → chọn cả 2 file `vending_machine.vhd` và `tb_vending_machine.vhd`.
3. Bấm **Compile → Compile All** (cả 2 file phải báo dấu tick xanh lá).
4. Bấm **Simulate → Start Simulation...** → mở mục `work` → chọn **`tb_vending_machine`** → bấm **OK**.
5. Ở khung `Objects`, bấm **`Ctrl + A` → chuột phải → Add Wave**.
6. Gõ lệnh **`run -all`** vào cửa sổ Transcript ở dưới cùng (hoặc bấm nút `Run -All`), rồi bấm biểu tượng **Zoom Full** (kính lúp xanh) để xem toàn bộ dạng sóng từ đầu đến cuối.

---

## Cách 3: Xem sơ đồ mạch tự sinh & Nạp Kit FPGA (Quartus Prime / Vivado)

Nếu bạn dùng **Intel Quartus Prime** hoặc **Xilinx Vivado** (thường dùng ở phòng lab HUST):
1. Tạo project mới, add file **`vending_machine.vhd`** làm **Top-Level Entity**.
2. Bấm **Compile / Synthesis** (chạy tổng hợp logic).
3. Mở **Tools → Netlist Viewers → RTL Viewer** (trên Quartus) hoặc **Open Elaborated Design → Schematic** (trên Vivado): phần mềm sẽ tự vẽ ra sơ đồ khối phần cứng gồm 2 Flip-Flop `Q_reg`, thanh ghi 4-bit `M_reg`, bộ cộng `SUM`, bộ so sánh `>` / `=` giống hệt kiến trúc 7 IC của bạn!
4. Nếu muốn nạp chạy thật lên **Kit FPGA** (như DE10-Lite / DE2 / Basys 3):
   - Gán chân (**Pin Planner**) cho `CLK`, `RSTn`, `C5`, `C10`, `CANCEL` vào nút nhấn/switch trên kit; `S0..S3`, `M[3:0]`, `THUA_5K` ra LED trên kit.
   - *(Lưu ý: nếu nối `CLK` vào nút nhấn cơ trên Kit FPGA thì cần thêm bộ lọc chống dội nút nhấn hoặc dùng xung chia từ clock 50 MHz xuống ~1 Hz; nếu cần mình có thể viết thêm module `top_fpga.vhd` bọc sẵn chia xung + chống dội + giải mã LED 7 đoạn cho bạn.)*

---

## Cách đọc nhanh dạng sóng kết quả (cho cả 4 test)

| Khoảng thời gian | Kịch bản đang chạy | Những đường sóng cần nhìn |
| :--- | :--- | :--- |
| `0 – 150 ns` | **Test 1 (Reset)** | `RSTn=0` → `S3=1`, `M=0`; sau khi `RSTn=1` + 1 sườn lên `CLK` → `S0=1` |
| `150 – 950 ns` | **Test 2 (`5k+5k+5k=15k`)** | `C5` lên `1` 3 lần → `M` tăng `0 → 1 → 2 → 3`; khi `M=3` thì `G_out=1, THUA_5K=0` → `S2=1` (nhả hàng) → `S3=1` (`M` về `0`) → `S0=1` |
| `950 – 1550 ns` | **Test 3 (`10k+10k=20k`)** | `C10` lên `1` 2 lần → `M` tăng `0 → 2 → 4`; khi `M=4` thì `G_out=1` và **`THUA_5K=1`** suốt lúc nhả hàng `S2` → `S3` xóa `M=0` → `S0` |
| `1550 – 1960 ns` | **Test 4 (`10k` rồi `CANCEL`)** | `M=2`, bật `CANCEL=1` → tại sườn lên `CLK`, `S3=1` ngay và **`M` tụt về `0`** → `S0=1` |
