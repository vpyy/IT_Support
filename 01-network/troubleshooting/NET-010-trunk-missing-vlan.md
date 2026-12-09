# Ticket #NET-010: Thiếu VLAN trên đường Trunk hoặc tắt/sai Sub-interface trên Router

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Cao (High) — Toàn bộ thiết bị thuộc `VLAN 20` bị cô lập khỏi Gateway và không xin được IP qua DHCP.
* **Thiết bị liên quan:** Switch `SW1` (cổng Trunk `Fa0/24`, cổng Access `Fa0/5`), Router `R1` (`GigabitEthernet0/0.20`), máy trạm `PC-POS` (`VLAN 20`).
* **Ảnh minh họa:** `GD1-ERR10-before.png` (trước khi sửa) | `GD1-ERR10-after.png` (sau khi sửa).

## 1. Cách tái hiện lỗi (Lab Reproduction)
* Truy cập CLI của `SW1`, giới hạn đường Trunk `Fa0/24` chỉ cho phép `VLAN 10` và `99` đi qua (bỏ quên `VLAN 20`):
```text
SW1# configure terminal
SW1(config)# interface fa0/24
SW1(config-if)# switchport trunk allowed vlan 10,99
SW1(config-if)# end
```

## 2. Triệu chứng sự cố
* Máy `PC-POS` (thuộc `VLAN 20`) không ping được Default Gateway `192.168.20.1` của chính mình và không thể xin lại IP qua DHCP.
* Chụp màn hình lỗi: `GD1-ERR10-before.png`.

## 3. Quá trình chẩn đoán (4 tầng)
1. **Cáp & Cổng (Layer 1–2):**
   * Trên `SW1`, chạy `show vlan brief` xác nhận cổng `Fa0/5` vẫn đang được gán đúng vào `VLAN 20 (POS-PRINT)`.
   * Chạy tiếp `show interfaces trunk` phát hiện mục `Vlans allowed on trunk` trên cổng `Fa0/24` chỉ liệt kê `10,99` — lưu lượng gắn thẻ `VLAN 20` bị chặn đứng ngay tại đường Trunk nối lên Router `R1`.

## 4. Nguyên nhân gốc rễ (Root Cause)
Cấu hình `switchport trunk allowed vlan 10,99` trên cổng uplink `Fa0/24` của Switch `SW1` đã loại bỏ `VLAN 20` khỏi danh sách VLAN được phép truyền qua đường Trunk lên Router `R1`.

## 5. Giải pháp khắc phục & Kiểm tra
* Truy cập CLI của `SW1`, mở lại toàn bộ VLAN (hoặc bổ sung `VLAN 20`) cho cổng Trunk `Fa0/24`:
```text
SW1> enable
SW1# configure terminal
SW1(config)# interface fa0/24
SW1(config-if)# switchport trunk allowed vlan all
SW1(config-if)# end
```
* Kiểm tra lại `show interfaces trunk` trên `SW1`; trên `PC-POS`, làm mới DHCP và chạy `ping 192.168.20.1` cùng `ping 8.8.8.8` $\rightarrow$ thông suốt.
* Chụp màn hình sau khi khắc phục: `GD1-ERR10-after.png`.
