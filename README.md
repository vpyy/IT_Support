# IT Support & Helpdesk Lab 

Kho lưu trữ quá trình thực hành, xây dựng hạ tầng mạng, quản trị hệ thống Windows/Linux, vận hành hệ thống Ticketing (GLPI) và xử lý sự cố theo quy trình chuẩn IT Helpdesk.

## 1. Mục tiêu lộ trình
- Làm chủ quy trình khoanh vùng và xử lý sự cố (Troubleshooting) từ tầng vật lý, mạng LAN/VLAN đến hệ điều hành và ứng dụng.
- Thành thạo quản trị Active Directory, phân quyền NTFS, triển khai Group Policy (GPO) và tự động hóa tác vụ bằng PowerShell.
- Vận hành hệ thống quản lý sự cố (GLPI) theo chuẩn SLA, biên soạn tài liệu hướng dẫn chuẩn (SOP) bằng tiếng Anh.
- Thực hành bảo mật thiết bị đầu cuối (BitLocker, VPN WireGuard, phân tích Phishing) và quản trị Microsoft 365 / Entra ID.

## 2. Môi trường & Công cụ Lab
- **Máy trạm thực hành (Host):** ASUS TUF Gaming (Windows 11, CPU hỗ trợ ảo hóa phần cứng, RAM 16GB, SSD).
- **Nền tảng ảo hóa & Mô phỏng:**
  - VMware Workstation Pro (chạy hệ thống máy chủ và máy trạm ảo trên mạng cô lập `VMnet2`).
  - Cisco Packet Tracer (mô phỏng hạ tầng mạng doanh nghiệp nhiều VLAN).
- **Hệ điều hành sử dụng trong Lab:** Windows Server 2022, Windows 11 Pro, Ubuntu Server 24.04 LTS.
- **Công cụ hỗ trợ:** Git, VS Code, PowerShell, Wireshark, draw.io, ShareX, Bitwarden.

## 3. Cấu trúc Portfolio
- [`01-network/`](./01-network) — Thiết kế mạng doanh nghiệp nhỏ (5 VLAN, Router-on-a-stick, DHCP, NAT, ACL) & 10 kịch bản xử lý lỗi mạng.
- [`02-active-directory/`](./02-active-directory) — Triển khai Domain Controller, quản lý OU/GPO, Print Server & script PowerShell onboarding/offboarding.
- [`03-ticketing-sop/`](./03-ticketing-sop) — Triển khai hệ thống GLPI trên Docker, xử lý 50+ ticket mô phỏng/thực tế & bộ 8 tài liệu SOP tiếng Anh.
- [`04-m365/`](./04-m365) — Quản trị người dùng, cấp phép License, cấu hình MFA, Shared Mailbox trên Microsoft 365 / Entra ID.
- [`05-hardware-os/`](./05-hardware-os) — Xử lý lỗi hệ điều hành Windows, sao lưu phục hồi (quy tắc 3-2-1) và kiểm tra phần cứng.
- [`06-security/`](./06-security) — Mã hóa ổ đĩa BitLocker, triển khai VPN WireGuard, phân tích email Phishing và phân quyền tối thiểu.
- [`support-log/`](./support-log) — Nhật ký hỗ trợ kỹ thuật thực tế.

