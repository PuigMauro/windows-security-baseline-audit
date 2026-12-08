# Methodology

## Objective

Review a limited set of local Windows security settings, classify each result, and record the findings in a text file.

## Scope

The script queries:

- System information (OS edition, build, PowerShell version, whether the session is elevated).
- Microsoft Defender status, and other antivirus products registered in Windows Security Center.
- Windows Firewall profiles: enabled state and default inbound action.
- BitLocker protection status of local volumes.
- Secure Boot status.
- Local Administrators group membership, and whether each member account is enabled.

## Procedure

1. Confirm that the device is owned by you or that you have written authorization to assess it.
2. Read the PowerShell script before running it.
3. Open PowerShell as administrator (BitLocker and Secure Boot checks require elevation) and run the script.
4. Review the Findings Summary and the result of each control in the generated report.
5. Investigate `UNAVAILABLE` or unexpected results using Windows settings, manual commands and official Microsoft documentation.
6. Remove sensitive details before sharing evidence.

## Interpreting results

| Status | Meaning |
|---|---|
| `OK` | The control is in the expected state. |
| `INFO` | Not a confirmed problem; depends on context (for example, another antivirus is registered instead of Defender). |
| `REVIEW` | A person should look at it and decide. |
| `ATTENTION` | A control is disabled or weak; fix it or document the accepted risk. |
| `UNAVAILABLE` | The check could not run. The result is unknown, not "bad". |

## Validating the tool

An audit is only useful if its results are reliable. Before trusting the script:

- Compare each result with an independent manual check (separate PowerShell queries and the Windows Security interface).
- Run the script in a non-elevated session and confirm that checks that need elevation are reported as `UNAVAILABLE`, not as made-up values.
- Read the generated report to confirm it does not expose computer names, account names or other personal identifiers.

## Limitations

- This is not a full vulnerability assessment. It does not assess patching, open ports, installed software, user behavior or network exposure.
- It does not test whether controls are configured correctly for a particular organization.
- Results are a point-in-time snapshot and depend on Windows version, permissions, hardware and available PowerShell modules.
- A setting reported as enabled does not guarantee effective protection.
- For third-party antivirus products, the script only reports that a product is registered in Windows Security Center. It does not verify that product's protection, updates or tamper protection.
- When the firewall's default inbound action is `NotConfigured`, the Windows default applies. The script reports the value that was measured.
- BitLocker availability differs between Windows editions, and Secure Boot cannot be queried on legacy BIOS systems.
- It was developed and tested on Windows 11 Home with Windows PowerShell 5.1. Other editions and PowerShell versions have not been tested.
- Local Administrators membership can include service or management accounts; do not remove accounts based only on this report.

## Safety and privacy

The script is designed to be read-only. It does not change firewall rules, antivirus settings, encryption settings, accounts or policies. Its only write operation is saving the report in the `reports` folder.

The report does not include the computer name, account names, SIDs or e-mail addresses; accounts are labelled generically. Generated reports are excluded from version control through `.gitignore`.

Never commit BitLocker recovery keys, passwords, tokens, private IP details that you consider sensitive, personal usernames, or unredacted system reports.
