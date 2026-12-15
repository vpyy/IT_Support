# 02 - Active Directory Lab (lab.local)

A small-business Windows domain built in VMware Workstation: one domain controller, a Windows client, automated user lifecycle with PowerShell, and Group Policy. Every issue I hit is documented as a ticket with symptoms, diagnosis, root cause and fix.

**Status:** Part A, B and C complete. Print server and OS/hardware exercises are in progress (see [Roadmap](#roadmap)).

## Architecture

| Machine | Role | Network | IP |
|---|---|---|---|
| DC01 (Windows Server 2022) | AD DS, DNS, DHCP, file shares | NAT (Internet) + LAN segment `LAB-LAN` | `10.10.10.10/24` (static) on LAB-LAN |
| WIN10-CL01 (Windows 10) | Domain client | LAN segment `LAB-LAN` | DHCP, scope `10.10.10.100-200` |

- Domain: `lab.local`
- Static range `10.10.10.1-99` (servers, printers), DHCP range `10.10.10.100-200` (no exclusions)
- OUs: `Accounting`, `HR`, `IT`, `Reception`, `Disabled-Users`, `Workstations`
- Security groups: `GG-Accounting`, `GG-HR`, `GG-IT`, `GG-Reception`

## Tools and versions

VMware Workstation, Windows Server 2022 (Evaluation), Windows 10, PowerShell 5.1, Group Policy Management Console.

## What I built

### Part A - Domain, DNS, DHCP
- Promoted DC01 to a domain controller for `lab.local`, configured DNS and a DHCP scope bound only to the LAB-LAN interface.
- Created the OU structure and a test user, joined the client to the domain and verified logon with a domain account (`whoami`, `nltest /dsgetdc:lab.local`).

### Part B - PowerShell automation (`scripts/`)

| Script | What it does |
|---|---|
| `New-SampleCsv.ps1` | Generates `data/users-sample.csv` with 50 **fake** users |
| `New-BulkUsers.ps1` | Onboarding from CSV: duplicate check, user in the correct OU, random temporary password with forced change at first logon, department security group, department share and personal home folder with NTFS permissions by group, log file without passwords |
| `Disable-User.ps1` | Offboarding: remove from groups, write date/operator/requester/reason into Description, disable, move to `Disabled-Users`, log |
| `Report-Users.ps1` | Exports users, status and last logon to CSV |

Result: 50 users created (second run skips all 50 as duplicates), 3 users offboarded. Sample logs are in `logs/`. Temporary passwords are written outside the repository and are never committed.

### Part C - Group Policy and file sharing

| GPO | Setting | Linked to | Why there | How I verified |
|---|---|---|---|---|
| **GPO-DriveMap** | User Preferences > Drive Maps: map `S:` to `\\DC01\<Department>`; Item-level targeting by security group (`GG-Accounting`, `GG-HR`, `GG-IT`, `GG-Reception`) | The 4 department OUs | It is a *User* configuration, so it must be linked to the OUs that contain the **users**. One GPO with targeting avoids maintaining four copies. | Logged on as users from two departments: `gpresult /r /scope user` lists the GPO, `net use` shows `S:` pointing to the correct share. |
| **GPO-BlockUSB** | Computer > Administrative Templates > System > Removable Storage Access: *Removable Disks: Deny read access* and *Deny write access* = Enabled | OU of the client computers (`Workstations`) | It is a *Computer* configuration, so it applies to the OU that contains the **computers**. Linked to one test OU first to limit the blast radius. Optical drives are intentionally not blocked, so ISO files can still be mounted in the lab. | `gpresult /r /scope computer` lists the GPO; `reg query HKLM\SOFTWARE\Policies\Microsoft\Windows\RemovableStorageDevices /s` shows `Deny_Read` and `Deny_Write` = `0x1`. |
| **GPO-ScreenLock** | Computer > Security Options: *Interactive logon: Machine inactivity limit* = 600 seconds | Domain `lab.local` | The requirement covers every machine, so it is linked at domain level and inherited by all OUs (LSDOU). | `gpresult /r /scope computer`; `reg query HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System /v InactivityTimeoutSecs` returns `0x258` (600). |
| **Default Domain Policy** (password and lockout) | Minimum password length 10; account lockout threshold 5 invalid attempts; lockout duration 15 min; reset counter after 15 min | Domain `lab.local` | Account policies only take effect when defined at **domain** level, so a GPO linked to an OU would not change them. | `Get-ADDefaultDomainPasswordPolicy` returns 10 / 5 / 00:15:00 / 00:15:00; `net accounts /domain` on the client; a test account was locked after 5 bad passwords (Event ID 4740) and unlocked with `Unlock-ADAccount`. |

**Processing order (LSDOU):** Local, Site, Domain, OU. A GPO applied later wins when settings conflict, so the OU closest to the object has the final say. Inheritance was checked with `Get-GPInheritance`.

## Troubleshooting log

Full table with commands, evidence and ticket links: [`troubleshooting/README.md`](troubleshooting/README.md).

| ID | Symptom | Root cause | Fix |
|---|---|---|---|
| AD-01 | Client got 169.254.x.x, static IP worked | DHCP scope range was entered as an Exclusion range (`Get-DhcpServerv4Statistics`: Discovers 40, Offers 0) | `Remove-DhcpServerv4ExclusionRange` |
| AD-02 | Computer account name typo in AD | Typo when naming the VM | Renamed via `sysdm.cpl` |
| AD-03 | `echo %logonserver%` printed literally | Variable not set in that session, domain was healthy | Verified with `nltest /dsgetdc:lab.local` |

Add the issues from Part B and C here as `AD-04`, `AD-05`, ... with their ticket IDs.

## Evidence

- Screenshots: [`screenshots/`](screenshots/) (naming `GD2-<part>-<n>-<topic>.png`)
- GPO reports (HTML export of every setting): [`gpo-reports/`](gpo-reports/)
- Scripts: [`scripts/`](scripts/), sample CSV: [`data/`](data/), sample logs: [`logs/`](logs/)
- Tickets: [`troubleshooting/`](troubleshooting/)

## What I learned

- A DHCP server can be healthy and still hand out nothing; server statistics (Discovers vs Offers) show where the conversation stops.
- User settings follow the OU of the user, computer settings follow the OU of the computer, and account policies only work at domain level.
- Disabling instead of deleting preserves SIDs, group history and data; removing groups first and moving the object last keeps the audit trail clear.
- Scripts that can be re-run safely (duplicate checks, logging, no secrets in logs) are what make bulk operations trustworthy.
