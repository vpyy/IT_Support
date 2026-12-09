# Ticket #NET-003: Mạng Wi-Fi Khách (VLAN 40) bị chặn hoàn toàn kết nối ra Internet

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Trung bình (Medium) — Ảnh hưởng trực tiếp đến trải nghiệm truy cập Internet của khách hàng sử dụng Wi-Fi.
* **Thiết bị liên quan:** Router `R1` (sub-interface `GigabitEthernet0/0.40`), Access Point `AP_GUEST`, thiết bị đầu cuối `LAPTOP-GUEST` (`192.168.40.21`).

## 1. Triệu chứng sự cố
* Thiết bị `LAPTOP-GUEST` kết nối Wi-Fi `AP_GUEST` thành công và nhận đúng địa chỉ IP động `192.168.40.21` từ DHCP.
* Tuy nhiên, khi người dùng truy cập Internet (`ping 8.8.8.8`), hệ thống lập tức trả về thông báo lỗi `Reply from 192.168.40.1: Destination host unreachable`.

## 2. Quá trình chẩn đoán
1. Thông báo `Destination host unreachable` phản hồi từ chính Default Gateway `192.168.40.1` chứng tỏ gói tin đã lên tới Router `R1` nhưng bị bộ lọc gói tin (ACL) từ chối chuyển tiếp.
2. Kiểm tra cấu hình các danh sách kiểm soát truy cập trên `R1` bằng lệnh `show access-lists` (hoặc `show running-config`): Danh sách `GUEST-ISOLATION` đang được áp dụng theo chiều đi vào (`in`) trên cổng `GigabitEthernet0/0.40` chỉ chứa 4 dòng lệnh `deny` các dải mạng nội bộ (`192.168.10.0`, `.20.0`, `.30.0`, `.99.0`) mà thiếu dòng lệnh cho phép lưu lượng hợp lệ ở cuối.

## 3. Nguyên nhân gốc rễ (Root Cause)
Theo nguyên tắc hoạt động của Cisco IOS, ở cuối mỗi Access Control List (ACL) luôn tồn tại một quy tắc ngầm định `deny ip any any` (chặn tất cả). Do thiếu câu lệnh `permit ip any any` ở cuối danh sách `GUEST-ISOLATION`, mọi gói tin không khớp với 4 dòng trên (bao gồm cả lưu lượng đi ra Internet `8.8.8.8`) đều bị luật ngầm chặn đứng.

## 4. Giải pháp khắc phục
```text
R1> enable
R1# configure terminal
R1(config)# ip access-list extended GUEST-ISOLATION
R1(config-ext-nacl)# permit ip any any
R1(config-ext-nacl)# end