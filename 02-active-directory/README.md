# Active Directory Bulk User Provisioning & Offboarding Lab

Dự án tự động hóa quy trình quản trị vòng đời tài khoản người dùng (IAM) trên Windows Server 2019 Active Directory (`lab.local`) sử dụng PowerShell.

## 1. Kiến trúc & Môi trường Lab
- **Domain Controller (`DC01`):** Windows Server 2019, IP `10.10.10.10` (`LAB-LAN`), cài đặt AD DS, DNS, DHCP, File Services.
- **Workstation (`WIN10-CL01`):** Windows 10 Pro, join domain `lab.local`, kiểm thử đăng nhập, ánh xạ ổ đĩa `H:` và phân quyền NTFS/SMB.
- **Cấu trúc OU:** `Accounting`, `HR`, `IT`, `Reception`, `Disabled-Users`.

## 2. Luồng hoạt động của các Script (`scripts/`)
1. **`New-SampleCsv.ps1`**: Sinh dữ liệu đầu vào gồm 50 nhân sự giả lập (`data/users-sample.csv`) phân bổ theo 4 phòng ban (`Accounting: 12`, `HR: 10`, `IT: 12`, `Reception: 16`).
2. **`New-BulkUsers.ps1`**: Đọc CSV đầu vào, tự động tạo Security Group theo phòng ban (`GG-<Department>`), tạo thư mục dùng chung (`\\DC01\<Department>`) và thư mục cá nhân (`\\DC01\Home\<Username>`), thiết lập quyền NTFS tối thiểu, tạo user AD, ép đổi mật khẩu lần đầu (`pwdLastSet = 0`) và xuất mật khẩu tạm ra thư mục bảo mật riêng biệt (`C:\LabSecrets\`). Hỗ trợ tính chất *Idempotent* (bỏ qua nếu user đã tồn tại).
3. **`Disable-User.ps1`**: Thu hồi quyền truy cập khi nhân sự nghỉ việc — gỡ toàn bộ Security Groups, vô hiệu hóa tài khoản (`Enabled = False`), ghi nhận người yêu cầu/lý do vào thuộc tính `Description` và di chuyển về `OU=Disabled-Users`.
4. **`Report-Users.ps1`**: Thống kê số lượng tài khoản đang hoạt động/vô hiệu hóa theo từng OU và xuất báo cáo CSV (`logs/user-report-<date>.csv`).

## 3. Hướng dẫn chạy nhanh
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
cd C:\AD-Lab\scripts

# 1. Tạo dữ liệu mẫu & cấp phát hàng loạt
.\New-SampleCsv.ps1
.\New-BulkUsers.ps1

# 2. Thu hồi tài khoản nghỉ việc
.\Disable-User.ps1 -Username an.nguyen,linh.le,trang.le -RequestedBy "HR - Test Manager" -Reason "Resigned (lab test)"

# 3. Xuất báo cáo tổng hợp
.\Report-Users.ps1