# Ticket #NET-006: Xóa/Sai cấu hình DHCP Pool khiến máy trạm không xin được IP

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Cao (High) — Toàn bộ thiết bị dùng DHCP trong `VLAN 30` không nhận được địa chỉ IP.
* **Thiết bị liên quan:** Router `R1` (DHCP Pool `CAMERA`), Switch `SW1` (cổng `Fa0/10`, `VLAN 30`), thiết bị `PC-CAM`.
* **Ảnh minh họa:** `GD1-ERR06-before.png` (trước khi sửa) | `GD1-ERR06-after.png` (sau khi sửa).

## 1. Cách tái hiện lỗi (Lab Reproduction)
* Truy cập CLI của `R1`, xóa DHCP Pool của phòng Camera (`CAMERA`):
```text
R1# configure terminal
R1(config)# no ip dhcp pool CAMERA
R1(config)# end
```
* Trên `PC-CAM`, vào **IP Configuration** bấm chuyển **Static** rồi bấm lại **DHCP** để làm mới yêu cầu xin IP.

## 2. Triệu chứng sự cố
* `PC-CAM` hiển thị thông báo `DHCP failed. APIPA is being used` và tự nhận địa chỉ IP dải `169.254.x.x`.
* Chụp màn hình lỗi: `GD1-ERR06-before.png`.

## 3. Quá trình chẩn đoán (4 tầng)
1. **Cáp & Cổng (Layer 1–2):** Chạy `show vlan brief` trên `SW1` thấy cổng `Fa0/10` vẫn thuộc đúng `VLAN 30 (CAMERA)` và hoạt động bình thường.
2. **Địa chỉ IP & Subnet (Layer 3):** Trên `R1`, chạy `show running-config` (hoặc `show ip dhcp binding`) phát hiện không còn cấu hình `ip dhcp pool CAMERA` để cấp phát IP cho dải mạng `192.168.30.0/24`.

## 4. Nguyên nhân gốc rễ (Root Cause)
DHCP Pool `CAMERA` trên Router `R1` đã bị xóa (hoặc cấu hình sai dải mạng), khiến yêu cầu DHCP Discover từ các thiết bị thuộc `VLAN 30` không có pool phù hợp để cấp phát địa chỉ IP động.

## 5. Giải pháp khắc phục & Kiểm tra
* Truy cập CLI của `R1`, tạo lại DHCP Pool `CAMERA` với đầy đủ thông số:
```text
R1> enable
R1# configure terminal
R1(config)# ip dhcp pool CAMERA
R1(dhcp-config)# network 192.168.30.0 255.255.255.0
R1(dhcp-config)# default-router 192.168.30.1
R1(dhcp-config)# dns-server 8.8.8.8
R1(dhcp-config)# end
```
* Làm mới DHCP trên `PC-CAM` $\rightarrow$ máy nhận lại địa chỉ IP hợp lệ `192.168.30.21` (Gateway `192.168.30.1`).
* Chụp màn hình sau khi khắc phục: `GD1-ERR06-after.png`.
