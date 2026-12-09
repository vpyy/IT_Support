# Ticket #NET-008: Sai Subnet Mask gây phân mảnh vùng mạng nội bộ

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Cao (High) — Máy trạm không thể liên lạc với Default Gateway dù cùng dải IP `192.168.10.x`.
* **Thiết bị liên quan:** Máy trạm `PC-STAFF` (`VLAN 10`), Router `R1` (`GigabitEthernet0/0.10` — `192.168.10.1/24`).
* **Ảnh minh họa:** `GD1-ERR08-before.png` (trước khi sửa) | `GD1-ERR08-after.png` (sau khi sửa).

## 1. Cách tái hiện lỗi (Lab Reproduction)
* Trên `PC-STAFF`, vào **Desktop** $\rightarrow$ **IP Configuration** $\rightarrow$ chuyển sang chế độ **Static**.
* Nhập IP `192.168.10.21`, Default Gateway `192.168.10.1`, nhưng cố tình nhập sai Subnet Mask thành `255.255.255.240` (`/28` — chỉ nhận diện được dải mạng từ `.16` đến `.31`).

## 2. Triệu chứng sự cố
* Trên `PC-STAFF`, chạy `ping 192.168.10.1` (Gateway nằm ngoài dải `.16`–`.31`) hoặc `ping 8.8.8.8` đều báo `Request timed out` (hoặc `Destination host unreachable`) dù địa chỉ IP vẫn thuộc dải `192.168.10.x`.
* Chụp màn hình lỗi: `GD1-ERR08-before.png`.

## 3. Quá trình chẩn đoán (4 tầng)
1. **Cáp & Cổng (Layer 1–2):** Kết nối vật lý và gán `VLAN 10` trên Switch `SW1` bình thường.
2. **Địa chỉ IP & Subnet / Gateway (Layer 3):** Chạy `ipconfig /all` trên `PC-STAFF` phát hiện Subnet Mask đang là `255.255.255.240` (`/28`) thay vì `255.255.255.0` (`/24`). Với `/28`, dải subnet của `PC-STAFF` là `192.168.10.16/28` (host khả dụng `.17`–`.30`), khiến hệ điều hành hiểu nhầm Default Gateway `192.168.10.1` nằm ở một mạng con khác và không thể gửi ARP phân giải MAC của Gateway.

## 4. Nguyên nhân gốc rễ (Root Cause)
Cấu hình sai Subnet Mask (`255.255.255.240` thay vì `255.255.255.0`) trên `PC-STAFF` làm thu hẹp phạm vi mạng nội bộ, tách rời máy trạm khỏi Default Gateway `192.168.10.1`.

## 5. Giải pháp khắc phục & Kiểm tra
* Chuyển `PC-STAFF` về lại chế độ **DHCP** (hoặc sửa lại Subnet Mask thành `255.255.255.0`).
* Kiểm tra lại thông số bằng `ipconfig /all`, sau đó chạy `ping 192.168.10.1` và `ping 8.8.8.8` $\rightarrow$ kết nối thông suốt.
* Chụp màn hình sau khi khắc phục: `GD1-ERR08-after.png`.
