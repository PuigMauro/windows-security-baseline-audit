# Windows Security Baseline Audit

![Platform](https://img.shields.io/badge/Platform-Windows%2011-0078D6?style=flat-square&logo=windows)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1-5391FE?style=flat-square&logo=powershell)
![Focus](https://img.shields.io/badge/Focus-CompTIA%20Security%2B-red?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)

A read-only PowerShell script that audits five core security settings on a Windows 11 system and generates a plain-text report with a classified findings summary. The report does not include computer or account names.

I built this project while preparing for the CompTIA Security+ exam to practice security configuration review, baseline verification, and tool validation: making sure an audit script reports accurate, verifiable results instead of silent errors or false assumptions.

> [!CAUTION]
> Use this script only on systems you own or have explicit authorization to administer.

## Audited Controls

| Control | What It Checks | Why It Matters |
| :--- | :--- | :--- |
| Microsoft Defender | Antivirus and real-time protection state, plus other antivirus products registered in Windows Security Center (`root/SecurityCenter2`). | Detects missing malware protection while avoiding false alarms when a third-party product is the active antivirus. |
| Windows Firewall | Enabled state and default inbound action for the `Domain`, `Private` and `Public` profiles. | Controls unsolicited inbound connections. The script reports the configured default action. |
| BitLocker | Protection and encryption status of local volumes. | Protects data at rest if the device is lost or stolen. |
| Secure Boot | UEFI Secure Boot firmware state. | Helps prevent unsigned or tampered boot software from loading at startup. |
| Local Administrators | Members of the local `Administrators` group and whether each account is enabled. | Supports least privilege by keeping administrative access visible and limited. |

## Getting Started

### Prerequisites

* **OS:** Windows 11. Developed and tested on Windows 11 Home only; other editions have not been tested.
* **Shell:** Windows PowerShell 5.1 (tested). PowerShell 7 has not been tested.
* **Privileges:** Administrator rights are required to query BitLocker and Secure Boot.

### Execution

1. Open PowerShell as Administrator.
2. Navigate to the repository directory and run the script:

```powershell
cd path\to\windows-security-baseline-audit
powershell -ExecutionPolicy Bypass -File .\scripts\Get-WindowsSecurityBaseline.ps1
```

`-ExecutionPolicy Bypass` applies only to this run and does not alter system-wide settings. The script makes no configuration changes; its only write operation is saving the report inside the `reports/` directory.

## Report Structure

Each run produces a timestamped plain-text report containing:

1. General system information (OS edition, build number, PowerShell version, and whether the session is elevated).
2. The result of each of the five controls.
3. A Findings Summary classifying each control.
4. Review notes describing the scope and limits of the audit.

### Finding Classifications

| Status | Meaning | Next Step |
| :--- | :--- | :--- |
| `OK` | The control is in the expected state. | No action needed. |
| `INFO` | Not a confirmed problem, but it depends on context (for example, another antivirus is registered instead of Defender). | Confirm it matches your setup. |
| `REVIEW` | A person should look at it and decide (for example, several enabled administrator accounts, or a default inbound action set to Allow). | Inspect manually and decide. |
| `ATTENTION` | A control is disabled or weak. | Fix the setting or document the accepted risk. |
| `UNAVAILABLE` | The check could not run (for example, missing elevation or an unsupported feature). The result is unknown, not "bad". | Re-run as Administrator or verify feature support. |

### Sample Output

Findings Summary from a real run in a **non-elevated** session on the test machine (hence the `UNAVAILABLE` results):

```text
=== FINDINGS SUMMARY ===
[INFO] Microsoft Defender: Defender is not active; another antivirus is registered (Bitdefender Antivirus). No protection gap confirmed, but the other product's real state was not independently verified.
    Recommendation: Confirm in the other product that real-time protection and updates are enabled.
[OK] Windows Firewall: Firewall is enabled on all profiles. Default inbound action is Block or NotConfigured (the Windows default, which blocks unsolicited inbound connections).
[UNAVAILABLE] BitLocker: Could not read BitLocker status; encryption state is unknown.
[UNAVAILABLE] Secure Boot: Could not determine Secure Boot state.
[REVIEW] Local Administrators: 2 enabled user accounts have administrator rights. The account used for this audit is one of them.
    Recommendation: Keep the minimum number of administrators; use a standard account for daily work and an administrator account only when needed.
```

## Privacy

Audit reports can contain details that should not be shared publicly. The script does not collect computer names, usernames, SIDs or e-mail addresses, and it labels local accounts generically (`Account 1`, `Account 2`).

Generated reports in `reports/` are excluded from version control through `.gitignore`; only [`reports/REPORT-TEMPLATE.md`](reports/REPORT-TEMPLATE.md) is published. Review any generated report before sharing it.

## Validation and Lessons Learned

A key part of this project was comparing the script's output against manual PowerShell queries and the Windows Security interface. That testing found several problems in early versions:

1. **Silent failures:** Early drafts suppressed errors, so a failed query could produce an empty value that looked like a result. Failed checks are now reported as `UNAVAILABLE` with the likely cause.
2. **Antivirus filter false positive:** The filter that looks for other antivirus products excluded any name containing "Defender", which also removed a third-party suite whose name contains that word. The report claimed no other antivirus existed. The filter now excludes only Windows Defender.
3. **Overstated firewall claim:** The report said inbound traffic was blocked by default when the measured value was `NotConfigured`. The wording now states what was measured: the value is Block or NotConfigured, and NotConfigured means the Windows default applies.
4. **Header encoding corruption:** Writing the file with two different encodings garbled the first lines of the report. The report is now written in a single operation with one encoding (UTF-8).
5. **Privacy requirement not met:** The first reports exposed the computer name and account names. This was fixed and verified in the output.
6. **Privilege testing:** The script was also run in a non-elevated session to confirm that BitLocker and Secure Boot appear as `UNAVAILABLE` and not as false values.

## Limitations

* **Point-in-time snapshot:** It checks configuration at the moment it runs. It does not assess patching, open ports, installed software, user behavior or network exposure.
* **Third-party antivirus:** It only reports that a product is registered in Windows Security Center. It does not verify that product's real-time protection, updates or tamper protection.
* **Tested scope:** Developed and tested on Windows 11 Home with Windows PowerShell 5.1. BitLocker availability differs between editions, and Secure Boot cannot be queried on legacy BIOS systems.
* **Educational scope:** It does not certify that a computer is secure or compliant with frameworks such as CIS Benchmarks or NIST.

See [`docs/METHODOLOGY.md`](docs/METHODOLOGY.md) for further details on scope and method.

## Repository Structure

```text
windows-security-baseline-audit/
├── docs/
│   └── METHODOLOGY.md
├── reports/
│   └── REPORT-TEMPLATE.md
├── scripts/
│   └── Get-WindowsSecurityBaseline.ps1
├── .gitignore
├── LICENSE
└── README.md
```

## Development and AI Assistance

This project was developed with AI assistance. ChatGPT produced the initial script and project structure, and Claude revised the script and documentation.

My part was defining the audit requirements and privacy rules, running the script on a live Windows 11 system, cross-checking its results against manual commands, and reviewing and documenting the findings and limitations. I am responsible for what is published here, and I do not claim to have written every line from scratch.

## License

See the [`LICENSE`](LICENSE) file for details.
