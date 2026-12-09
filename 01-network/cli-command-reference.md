# Tài liệu Giải thích Câu lệnh CLI — Phase 1: Small Business Network

## 1. Cấu hình Switch (`SW1` — Cisco Catalyst 2960)

### 1.1. Chế độ truy cập & Đặt tên thiết bị
| Câu lệnh | Ý nghĩa kỹ thuật |
| :--- | :--- |
| `enable` | Chuyển từ chế độ người dùng cơ bản (`Switch>`) sang chế độ đặc quyền (`Switch#`) để có quyền xem và sửa cấu hình. |
| `configure terminal` | Vào chế độ cấu hình toàn cục (`Switch(config)#`) để thay đổi thông số hoạt động của thiết bị. |
| `hostname SW1` | Đổi tên hiển thị của Switch thành `SW1` giúp dễ nhận diện khi quản trị nhiều thiết bị cùng lúc. |

### 1.2. Khởi tạo VLAN
| Câu lệnh | Ý nghĩa kỹ thuật |
| :--- | :--- |
| `vlan 10` (tương tự `20`, `30`, `40`, `99`) | Khởi tạo VLAN ảo với mã số ID tương ứng trong cơ sở dữ liệu VLAN của Switch. |
| `name STAFF` (tương tự `POS-PRINT`, `CAMERA`, `GUEST`, `MGMT`) | Đặt tên gợi nhớ cho từng VLAN theo chức năng phòng ban để dễ quản lý và kiểm tra. |

### 1.3. Gán cổng Access và cấu hình Trunk
| Câu lệnh | Ý nghĩa kỹ thuật |
| :--- | :--- |
| `interface range fa0/1-4` | Chọn cùng lúc nhiều cổng vật lý (từ `FastEthernet0/1` đến `0/4`) để áp dụng chung cấu hình. |
| `switchport mode access` | Ép các cổng này hoạt động ở chế độ **Access**, chỉ kết nối với thiết bị đầu cuối (PC, Printer, AP) và thuộc duy nhất 1 VLAN. |
| `switchport access vlan 10` | Gán nhóm cổng đang chọn vào VLAN 10 (`STAFF`). |
| `interface fa0/24` | Chọn cổng vật lý `FastEthernet0/24` (cổng đấu nối trực tiếp lên Router `R1`). |
| `switchport mode trunk` | Kích hoạt chế độ **Trunk** (chuẩn IEEE 802.1Q), cho phép lưu lượng của tất cả các VLAN cùng đi qua 1 sợi cáp duy nhất lên Router bằng cách gắn thẻ VLAN ID vào mỗi khung dữ liệu. |
| `end` | Thoát trực tiếp từ chế độ cấu hình cổng về chế độ đặc quyền (`SW1#`). |

---

## 2. Cấu hình Router (`R1` — Cisco 2911)

### 2.1. Router-on-a-stick (Sub-interfaces) & Cổng WAN
| Câu lệnh | Ý nghĩa kỹ thuật |
| :--- | :--- |
| `interface g0/0` $\rightarrow$ `no shutdown` | Bật cổng vật lý `GigabitEthernet0/0` (mặc định các cổng Router bị tắt). Cổng vật lý phải bật thì các cổng ảo con bên trong mới hoạt động. |
| `interface g0/0.10` | Tạo cổng ảo con (**sub-interface**) số `.10` trên cổng vật lý `g0/0` để định tuyến cho VLAN 10. |
| `encapsulation dot1Q 10` | Quy định cổng ảo này sử dụng giao thức đóng gói thẻ **802.1Q** và chỉ xử lý các gói tin mang nhãn **VLAN 10** từ Switch gửi lên. |
| `ip address 192.168.10.1 255.255.255.0` | Gán địa chỉ IP và Subnet Mask cho cổng ảo — đóng vai trò là **Default Gateway** cho toàn bộ thiết bị thuộc VLAN 10. |
| `interface g0/1` $\rightarrow$ `ip address 8.8.8.1 255.255.255.0` | Gán IP tĩnh cho cổng hướng ra mạng ngoài (WAN) nối với máy chủ giả lập `ISP-WEB`. |

### 2.2. Dịch vụ cấp phát IP động (DHCP Server)
| Câu lệnh | Ý nghĩa kỹ thuật |
| :--- | :--- |
| `ip dhcp excluded-address 192.168.10.1 192.168.10.20` | Loại trừ dải IP từ `.1` đến `.20` khỏi kho cấp phát tự động để dành cho Default Gateway (`.1`) và đặt IP tĩnh cho thiết bị hạ tầng (máy in, camera, AP). |
| `ip dhcp pool STAFF` | Tạo vùng cấp phát địa chỉ IP tự động đặt tên là `STAFF`. |
| `network 192.168.10.0 255.255.255.0` | Khai báo dải mạng tổng mà DHCP Pool này quản lý (cấp thực tế từ `.21` đến `.254`). |
| `default-router 192.168.10.1` | Tự động gửi kèm thông số Default Gateway cho thiết bị nhận IP. |
| `dns-server 8.8.8.8` | Tự động gửi kèm địa chỉ máy chủ DNS cho thiết bị nhận IP. |

### 2.3. Dịch địa chỉ mạng ra Internet (NAT Overload / PAT)
| Câu lệnh | Ý nghĩa kỹ thuật |
| :--- | :--- |
| `ip nat inside` | Khai báo trên các sub-interface (`g0/0.10` đến `.99`) để đánh dấu đây là phía mạng nội bộ (nguồn phát sinh IP Private). |
| `ip nat outside` | Khai báo trên cổng `g0/1` để đánh dấu đây là cổng hướng ra mạng bên ngoài (Internet). |
| `access-list 1 permit 192.168.0.0 0.0.255.255` | Tạo Standard ACL số `1` nhằm nhận diện toàn bộ dải IP nội bộ `192.168.x.x` được phép dịch địa chỉ ra ngoài. |
| `ip nat inside source list 1 interface g0/1 overload` | Kích hoạt PAT: dịch toàn bộ IP thuộc `list 1` sang địa chỉ IP duy nhất của cổng `g0/1` (`8.8.8.1`), sử dụng thêm số hiệu cổng (Port) để phân biệt từng phiên kết nối của nhiều máy trạm cùng lúc. |

### 2.4. Kiểm soát truy cập & Cách ly mạng Khách (Extended ACL)
| Câu lệnh | Ý nghĩa kỹ thuật |
| :--- | :--- |
| `ip access-list extended GUEST-ISOLATION` | Tạo danh sách kiểm soát truy cập mở rộng (lọc theo cả IP nguồn và IP đích) đặt tên là `GUEST-ISOLATION`. |
| `deny ip 192.168.40.0 0.0.0.255 192.168.10.0 0.0.0.255` | Chặn mọi lưu lượng IP xuất phát từ mạng Khách (`VLAN 40`) truy cập sang mạng Nhân viên (`VLAN 10`). Áp dụng tương tự cho `VLAN 20`, `30` và `99`. |
| `permit ip any any` | Cho phép tất cả các lưu lượng còn lại (bao gồm lưu lượng đi ra Internet `8.8.8.8`), tránh bị luật ngầm `deny any` ở cuối ACL chặn toàn bộ kết nối. |
| `interface g0/0.40` $\rightarrow$ `ip access-group GUEST-ISOLATION in` | Áp đặt ACL lên cổng con của `VLAN 40` theo chiều **đi vào (`in`)** Router để lọc và chặn gói tin vi phạm ngay lập tức trước khi định tuyến. |

---

## 3. Lệnh Kiểm tra & Lưu trữ Hệ thống (Verification & Maintenance)

| Câu lệnh | Thiết bị | Mục đích sử dụng |
| :--- | :--- | :--- |
| `show vlan brief` | `SW1` | Kiểm tra danh sách VLAN đã tạo và các cổng vật lý đang thuộc từng VLAN. |
| `show interfaces trunk` | `SW1` | Kiểm tra trạng thái đường Trunk (`Fa0/24`) và danh sách VLAN được phép đi qua. |
| `show ip interface brief` | `R1` | Kiểm tra nhanh IP và trạng thái hoạt động (`up/up`) của toàn bộ cổng vật lý và cổng ảo trên Router. |
| `show ip dhcp binding` | `R1` | Xem bảng danh sách địa chỉ IP đã cấp phát thành công kèm địa chỉ MAC của từng máy khách. |
| `show ip nat translations` | `R1` | Kiểm tra bảng ánh xạ chuyển đổi địa chỉ IP nội bộ (`Inside local`) sang IP ngoài (`Inside global`) và số port đang hoạt động. |
| `show access-lists` | `R1` | Kiểm tra nội dung các dòng luật ACL và số lượng gói tin khớp (`matches`) bị chặn hoặc cho phép. |
| `copy running-config startup-config` | `R1`, `SW1` | Lưu toàn bộ cấu hình đang chạy trên RAM vào bộ nhớ NVRAM để không bị mất khi khởi động lại thiết bị. |

---

## 4. Quy trình Chẩn đoán Lỗi Mạng 4 Tầng (4-Layer Troubleshooting)

| Tầng kiểm tra | Câu lệnh trên PC (Windows CLI) | Câu lệnh trên Switch / Router (Cisco IOS) | Mục đích chẩn đoán |
| :--- | :--- | :--- | :--- |
| **1. Cáp & Cổng (Layer 1–2)** | Kiểm tra biểu tượng kết nối mạng | `show ip interface brief`<br>`show vlan brief`<br>`show interfaces trunk` | Xem cổng có bị `administratively down` không, cổng Access đã gán đúng VLAN chưa và Trunk có cho phép VLAN đi qua không. |
| **2. Địa chỉ IP & Subnet (Layer 3)** | `ipconfig /all`<br>`ipconfig /release` & `ipconfig /renew`<br>`arp -a` | `show ip dhcp binding`<br>`show running-config` | Kiểm tra PC có bị lỗi APIPA (`169.254.x.x`), sai Subnet Mask, trùng IP/MAC (`arp -a`) hoặc DHCP Pool trên Router có bị thiếu không. |
| **3. Định tuyến & Gateway (Layer 3)** | `ping <Default-Gateway>`<br>`tracert 8.8.8.8` | `show ip route`<br>`show ip nat translations`<br>`show access-lists` | Xác định gói tin có tới được Gateway không, có bị ACL chặn nhầm hoặc thiếu chiều `ip nat outside` khi ra Internet không. |
| **4. Phân giải tên miền (Layer 7)** | `nslookup google.com`<br>`ping google.com` | `show running-config` (mục `dns-server`) | Phân biệt lỗi mất mạng hoàn toàn (ping IP cũng rớt) với lỗi sai máy chủ DNS (ping IP được nhưng ping tên miền thất bại). |