# Windows Security Baseline Audit

A beginner-friendly, read-only PowerShell project for reviewing selected Windows security settings on a computer you own or are authorized to administer.

## Project purpose

This project collects a small set of Windows security configuration details and writes them to a text report. It is intended for learning endpoint security, security auditing, and technical documentation.

**Important:** This is a learning project, not a certified compliance assessment or a replacement for an enterprise security tool. The script does not change system settings.

## What it checks

- Windows version and computer name
- Microsoft Defender Antivirus status (when available)
- Windows Firewall profile status
- BitLocker volume protection status (when available)
- Secure Boot status (when supported)
- Local Administrators group membership

Some checks may return `Unavailable` depending on Windows edition, permissions, hardware, or installed modules.

## Requirements

- Windows 10 or Windows 11
- Windows PowerShell 5.1 or PowerShell 7+
- Administrator privileges are recommended for the most complete results
- A computer you own or have explicit permission to assess

## Run the audit

1. Download or clone this repository.
2. Open PowerShell.
3. Change directory to the repository folder.
4. Run:

```powershell
.\scripts\Get-WindowsSecurityBaseline.ps1
```

If script execution policy blocks the script, do not change your system-wide policy just to run this project. Review the script first and follow your organization's approved process.

The report is saved to a `reports` folder beside the script, with a timestamp in its filename.

## Example repository structure

```text
windows-security-baseline-audit/
├── README.md
├── LICENSE
├── .gitignore
├── scripts/
│   └── Get-WindowsSecurityBaseline.ps1
├── docs/
│   └── METHODOLOGY.md
└── reports/
    └── REPORT-TEMPLATE.md
```

## How to interpret results

- `Enabled` generally indicates that the queried feature reports as enabled.
- `Disabled` indicates that the queried feature reports as disabled.
- `Unavailable` means the check could not be completed or the relevant feature/API was not available.
- A result alone does not prove that a device is secure or insecure. Investigate the context before drawing conclusions.

See [docs/METHODOLOGY.md](docs/METHODOLOGY.md) for scope and limitations.

## Results and evidence

Do not publish personal information, usernames, device names, public IP addresses, serial numbers, recovery keys, secrets, or organization-specific details. Review and sanitize reports before committing them to GitHub.

Use [reports/REPORT-TEMPLATE.md](reports/REPORT-TEMPLATE.md) to write up your own findings. Do not present the illustrative template as a real audit.

## Skills demonstrated

- Endpoint security fundamentals
- PowerShell scripting
- Security configuration review
- Technical documentation
- Responsible handling of system information

## Author

Created as a personal cybersecurity learning project.

If you publish this project, update this section with your own name and describe only the work you personally completed and understand.
