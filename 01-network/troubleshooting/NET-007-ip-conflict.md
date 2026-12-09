# Ticket #NET-007: Đặt IP tĩnh trùng với IP đang được cấp phát (IP Conflict)

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Trung bình (Medium) — Gây xung đột địa chỉ, mất ổn định hoặc rớt kết nối cho hai thiết bị trùng IP.
* **Thiết bị liên quan:** Switch `SW1` (cổng `Fa0/1`, `Fa0/2` thuộc `VLAN 10`), Router `R1`, máy trạm `PC-STAFF` (`192.168.10.21`) và máy kiểm thử `PC-TEST`.
* **Ảnh minh họa:** `GD1-ERR07-before.png` (trước khi sửa) | `GD1-ERR07-after.png` (sau khi sửa).

## 1. Cách tái hiện lỗi (Lab Reproduction)
* Đảm bảo `PC-STAFF` đang sử dụng IP động `192.168.10.21` (nằm trong vùng cấp phát DHCP).
* Kéo thêm 1 máy `PC-TEST` cắm vào cổng `Fa0/2` (thuộc `VLAN 10`) trên `SW1`, đặt IP tĩnh trùng hệt `192.168.10.21`, Subnet Mask `255.255.255.0`.

## 2. Triệu chứng sự cố
* Cửa sổ cảnh báo `"This IP address is already used in the network"` bật lên trên thiết bị.
* Chạy `arp -a` trong Command Prompt thấy xung đột ánh xạ IP–MAC cho địa chỉ `192.168.10.21`, kết nối mạng chập chờn hoặc mất gói tin.
* Chụp màn hình lỗi: `GD1-ERR07-before.png`.

## 3. Quá trình chẩn đoán (4 tầng)
1. **Cáp & Cổng (Layer 1–2):** Cả hai cổng `Fa0/1` và `Fa0/2` đều sáng đèn xanh và thuộc `VLAN 10`.
2. **Địa chỉ IP & Subnet (Layer 3):** Chạy `ipconfig` và `arp -a` trên máy trạm, kết hợp kiểm tra `show ip dhcp binding` trên `R1` phát hiện địa chỉ `192.168.10.21` đã được DHCP cấp phát cho địa chỉ MAC của `PC-STAFF`, nhưng lại xuất hiện một địa chỉ MAC thứ hai (của `PC-TEST`) đang chiếm dụng cùng IP này.

## 4. Nguyên nhân gốc rễ (Root Cause)
Thiết bị mới (`PC-TEST`) được cấu hình IP tĩnh nằm trong dải cấp phát động của DHCP (`192.168.10.21` trở lên) thay vì dải loại trừ (`192.168.10.1` – `192.168.10.20`), dẫn đến trùng lặp địa chỉ IP trong cùng broadcast domain (`VLAN 10`).

## 5. Giải pháp khắc phục & Kiểm tra
* Chuyển `PC-TEST` sang chế độ **DHCP** để tự động nhận IP mới hợp lệ (`192.168.10.22`), hoặc cấu hình IP tĩnh nằm trong dải loại trừ (`ip dhcp excluded-address`, ví dụ `192.168.10.10`).
* Sau khi kiểm tra hết xung đột (`arp -a` và `ping` ổn định), gỡ bỏ `PC-TEST` khỏi sơ đồ sạch.
* Chụp màn hình sau khi khắc phục: `GD1-ERR07-after.png`.
