# Ticket #NET-002: Mất chức năng dịch địa chỉ NAT ra Internet trên Router R1

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Nghiêm trọng (Critical) — Gián đoạn tính năng biên dịch địa chỉ ra mạng ngoài của toàn bộ mạng nội bộ.
* **Thiết bị liên quan:** Router `R1` (Cisco 2911 — cổng `GigabitEthernet0/1`), máy trạm `PC-STAFF` (`192.168.10.21`), máy chủ giả lập `ISP-WEB` (`8.8.8.8`).

## 1. Triệu chứng sự cố
* Các máy trạm nội bộ vẫn giao tiếp với nhau bình thường (Inter-VLAN Routing hoạt động).
* Trong môi trường Internet thực tế, toàn bộ máy trạm nội bộ mất kết nối Internet (`Request timed out`). Trên mô hình Packet Tracer, dù gói tin đi tới được `ISP-WEB` nhờ định tuyến trực tiếp, bảng dịch địa chỉ NAT trên Router `R1` hoàn toàn trống rỗng (`show ip nat translations` không ghi nhận phiên dịch nào).

## 2. Quá trình chẩn đoán
1. Từ máy trạm `PC-STAFF`, thực hiện kiểm tra kết nối ra địa chỉ ngoài bằng lệnh `ping 8.8.8.8`.
2. Trên CLI của Router `R1`, xóa bộ nhớ đệm NAT cũ bằng lệnh `clear ip nat translation *` và kiểm tra bảng ánh xạ bằng `show ip nat translations`: Không có bản ghi chuyển đổi từ `192.168.10.21` sang `8.8.8.1` nào được tạo ra.
3. Kiểm tra cấu hình cổng WAN `GigabitEthernet0/1` bằng lệnh `show running-config`: Phát hiện cổng `GigabitEthernet0/1` chỉ có địa chỉ IP `8.8.8.1 255.255.255.0` mà bị thiếu câu lệnh khai báo chiều ra `ip nat outside`.

## 3. Nguyên nhân gốc rễ (Root Cause)
Cổng WAN `GigabitEthernet0/1` thiếu cấu hình `ip nat outside`. Vì NAT Overload yêu cầu phải có đủ cả hai chiều `ip nat inside` (trên các sub-interface nội bộ) và `ip nat outside` (trên cổng hướng ra ISP), Router đã bỏ qua bước dịch địa chỉ Private (`192.168.x.x`) sang Public IP (`8.8.8.1`).

## 4. Giải pháp khắc phục
```text
R1> enable
R1# configure terminal
R1(config)# interface g0/1
R1(config-if)# ip nat outside
R1(config-if)# end