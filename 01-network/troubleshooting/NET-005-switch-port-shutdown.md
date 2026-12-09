# Ticket #NET-005: Tắt cổng Switch (shutdown) gây mất kết nối vật lý hoàn toàn

* **Giai đoạn:** Phase 1 — Small Business Network
* **Mức độ ưu tiên:** Cao (High) — Thiết bị đầu cuối mất kết nối mạng hoàn toàn ở tầng vật lý.
* **Thiết bị liên quan:** Switch `SW1` (cổng `FastEthernet0/5`, `VLAN 20`), máy trạm `PC-POS` (`192.168.20.21`).
* **Ảnh minh họa:** `GD1-ERR05-before.png` (trước khi sửa) | `GD1-ERR05-after.png` (sau khi sửa).

## 1. Cách tái hiện lỗi (Lab Reproduction)
* Truy cập CLI của `SW1`, tắt cổng `Fa0/5` đang kết nối với `PC-POS`:
```text
SW1# configure terminal
SW1(config)# interface fa0/5
SW1(config-if)# shutdown
SW1(config-if)# end
```

## 2. Triệu chứng sự cố
* Đèn tín hiệu kết nối từ `SW1` xuống `PC-POS` chuyển sang đỏ/tắt.
* Trên `PC-POS`, chạy `ping 192.168.20.1` báo `Request timed out` / `General failure`.
* Chụp màn hình lỗi: `GD1-ERR05-before.png`.

## 3. Quá trình chẩn đoán (4 tầng)
1. **Cáp & Cổng (Layer 1–2):**
   * Kiểm tra trực quan thấy đèn link trên cổng nối tới `PC-POS` đã tắt.
   * Chạy lệnh `show ip interface brief` trên `SW1`: phát hiện dòng `FastEthernet0/5` hiển thị trạng thái `administratively down / down` (bị quản trị viên tắt bằng lệnh `shutdown`).

## 4. Nguyên nhân gốc rễ (Root Cause)
Cổng `FastEthernet0/5` trên Switch `SW1` đang ở trạng thái vô hiệu hóa hành chính (`administratively down`) do có cấu hình `shutdown`, ngắt hoàn toàn kết nối Layer 1 giữa Switch và `PC-POS`.

## 5. Giải pháp khắc phục & Kiểm tra
* Truy cập CLI của `SW1` và bật lại cổng `Fa0/5`:
```text
SW1> enable
SW1# configure terminal
SW1(config)# interface fa0/5
SW1(config-if)# no shutdown
SW1(config-if)# end
```
* Kiểm tra kết quả: Đèn cổng chuyển sang xanh lá; trên `PC-POS`, chạy `ping 192.168.20.1` và `ping 8.8.8.8` đều thông suốt.
* Chụp màn hình sau khi khắc phục: `GD1-ERR05-after.png`.
