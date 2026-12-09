# Báo cáo Xử lý Sự cố Mạng (Troubleshooting Log) — Phase 1

Tài liệu ghi nhận quy trình tiếp nhận, chẩn đoán nguyên nhân gốc rễ (Root Cause Analysis) và khắc phục 3 sự cố điển hình trên hạ tầng mạng doanh nghiệp nhỏ (`R1` Cisco 2911 & `SW1` Cisco 2960).

---

## Ticket #NET-001: Máy trạm PC-STAFF không nhận được IP từ DHCP (Lỗi APIPA 169.254.x.x)

* **Mức độ ưu tiên:** Cao (High) — Ảnh hưởng trực tiếp đến người dùng cuối.
* **Triệu chứng:** Máy tính `PC-STAFF` (cắm cổng `Fa0/1` trên `SW1`) báo mất kết nối mạng. Kiểm tra cấu hình mạng thấy nhận địa chỉ tự cấp `169.254.x.x`, Default Gateway trống.
* **Quá trình chẩn đoán:**
  1. Kiểm tra trên `R1` bằng lệnh `show ip dhcp pool` và `show ip interface brief`: Dịch vụ DHCP cho VLAN 10 (`192.168.10.0/24`) và sub-interface `g0/0.10` vẫn hoạt động bình thường (`up/up`).
  2. Kiểm tra trên `SW1` bằng lệnh `show vlan brief`: Cổng `Fa0/1` không xuất hiện trong `VLAN 10 (STAFF)`.
  3. Chạy tiếp `show interfaces trunk` trên `SW1`: Phát hiện cổng `Fa0/1` đang bị cấu hình nhầm ở chế độ `trunk` thay vì `access`.
* **Nguyên nhân gốc rễ (Root Cause):** Cổng `Fa0/1` cấu hình sai mode (`trunk`), khiến khung dữ liệu DHCP Discover từ PC gửi lên không được gắn thẻ `VLAN 10`, dẫn đến Router `R1` từ chối xử lý.
* **Giải pháp khắc phục:**
  ```text
  SW1(config)# interface fa0/1
  SW1(config-if)# switchport mode access
  SW1(config-if)# switchport access vlan 10