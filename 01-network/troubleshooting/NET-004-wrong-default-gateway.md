# Ticket #NET-004: Sai Default Gateway trên máy trạm

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Cao (High) — Máy trạm không thể giao tiếp liên mạng (Inter-VLAN) hoặc truy cập Internet.
* **Thiết bị liên quan:** Máy trạm `PC-STAFF` (`VLAN 10`, cổng `Fa0/1` trên `SW1`), Router `R1` (sub-interface `GigabitEthernet0/0.10` — `192.168.10.1`).
* **Ảnh minh họa:** `GD1-ERR04-before.png` (trước khi sửa) | `GD1-ERR04-after.png` (sau khi sửa).

## 1. Cách tái hiện lỗi (Lab Reproduction)
* Mở `PC-STAFF` $\rightarrow$ **Desktop** $\rightarrow$ **IP Configuration** $\rightarrow$ chuyển sang chế độ **Static**.
* Nhập IP `192.168.10.21`, Subnet Mask `255.255.255.0`, và cố tình nhập sai Default Gateway thành `192.168.10.254` (hoặc `192.168.20.1`).

## 2. Triệu chứng sự cố
* Mở Command Prompt trên `PC-STAFF`:
  * `ping 192.168.10.1` (cùng VLAN 10) $\rightarrow$ thành công (`Reply from 192.168.10.1`).
  * `ping 192.168.20.21` (khác VLAN) và `ping 8.8.8.8` (ra ngoài Internet) $\rightarrow$ thất bại (`Request timed out`).
* Chụp màn hình lỗi: `GD1-ERR04-before.png`.

## 3. Quá trình chẩn đoán (4 tầng)
1. **Cáp & Cổng (Layer 1–2):** Đèn cổng xanh bình thường, máy trạm ping được thiết bị nội bộ cùng `VLAN 10`.
2. **Địa chỉ IP & Subnet (Layer 3):** Chạy `ipconfig` trên `PC-STAFF` xác nhận IP `192.168.10.21` và Subnet Mask `255.255.255.0` hợp lệ.
3. **Định tuyến & Gateway (Layer 3):** Kết quả `ipconfig` và `tracert 8.8.8.8` cho thấy máy trạm đang trỏ Default Gateway về địa chỉ không tồn tại `192.168.10.254` thay vì `192.168.10.1`, nên gói tin không tìm thấy Gateway để thoát khỏi `VLAN 10`.

## 4. Nguyên nhân gốc rễ (Root Cause)
Cấu hình IP tĩnh trên máy trạm `PC-STAFF` bị nhập sai địa chỉ Default Gateway (`192.168.10.254` thay vì IP của sub-interface `g0/0.10` là `192.168.10.1`), khiến mọi lưu lượng đi ra ngoài subnet `192.168.10.0/24` không thể chuyển tiếp lên Router `R1`.

## 5. Giải pháp khắc phục & Kiểm tra
* Trên `PC-STAFF`, vào **Desktop** $\rightarrow$ **IP Configuration**, bật lại chế độ **DHCP** để máy tự động nhận đúng thông số từ Router `R1`:
  * IPv4 Address: `192.168.10.21`
  * Subnet Mask: `255.255.255.0`
  * Default Gateway: `192.168.10.1`
  * DNS Server: `8.8.8.8`
* Kiểm tra lại bằng `ping 192.168.20.21` và `ping 8.8.8.8` $\rightarrow$ thành công.
* Chụp màn hình sau khi khắc phục: `GD1-ERR04-after.png`.
