# Ticket #NET-009: Sai địa chỉ DNS Server (Ping IP được nhưng không truy cập được tên miền)

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Trung bình (Medium) — Người dùng không truy cập được website/dịch vụ qua tên miền dù mạng Internet vẫn thông.
* **Thiết bị liên quan:** Máy trạm `PC-STAFF` (`192.168.10.21`), Router `R1` (DHCP Pool `STAFF`).
* **Ảnh minh họa:** `GD1-ERR09-before.png` (trước khi sửa) | `GD1-ERR09-after.png` (sau khi sửa).

## 1. Cách tái hiện lỗi (Lab Reproduction)
* Trên `PC-STAFF`, chuyển sang chế độ **Static** (hoặc chỉnh trong DHCP Pool): giữ nguyên IP `192.168.10.21`, Subnet Mask `255.255.255.0`, Default Gateway `192.168.10.1`, nhưng đặt sai **DNS Server** thành `1.2.3.4`.

## 2. Triệu chứng sự cố
* Mở Command Prompt trên `PC-STAFF`:
  * `ping 8.8.8.8` $\rightarrow$ thành công (`Reply from 8.8.8.8`).
  * `ping google.com` $\rightarrow$ báo lỗi `Ping request could not find host google.com`.
  * `nslookup google.com` $\rightarrow$ báo `Request timed out`.
* Chụp màn hình lỗi: `GD1-ERR09-before.png`.

## 3. Quá trình chẩn đoán (4 tầng)
1. **Cáp & Cổng / IP / Gateway (Layer 1–3):** Đều thông suốt vì máy trạm ping thành công tới địa chỉ IP ngoài `8.8.8.8`.
2. **Phân giải tên miền (Layer 7):** Chạy `ipconfig /all` và `nslookup google.com` trên `PC-STAFF` phát hiện máy đang trỏ về máy chủ DNS không tồn tại `1.2.3.4`, nên không thể phân giải tên miền sang địa chỉ IP.

## 4. Nguyên nhân gốc rễ (Root Cause)
Địa chỉ DNS Server trên máy trạm (hoặc trong DHCP Pool) bị cấu hình sai thành `1.2.3.4` (không phản hồi truy vấn DNS) thay vì máy chủ DNS hợp lệ `8.8.8.8`.

## 5. Giải pháp khắc phục & Kiểm tra
* Bật lại chế độ **DHCP** trên `PC-STAFF` (hoặc cập nhật `dns-server 8.8.8.8` trong DHCP Pool trên `R1` nếu sửa ở cấp Router) để máy nhận lại DNS Server `8.8.8.8`.
* Kiểm tra bằng `nslookup google.com` và `ping google.com` $\rightarrow$ phân giải tên miền và kết nối thành công.
* Chụp màn hình sau khi khắc phục: `GD1-ERR09-after.png`.
