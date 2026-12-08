# Methodology

## Objective

Review a limited set of local Windows security settings and record the results in a text file.

## Scope

The script queries system information, Microsoft Defender status, Windows Firewall profiles, BitLocker status, Secure Boot status, and local Administrators group membership.

## Procedure

1. Confirm that the device is owned by you or that you have written authorization to assess it.
2. Read the PowerShell script before running it.
3. Run the script from a PowerShell session.
4. Review the generated report.
5. Investigate unavailable or unexpected results using Windows settings and official Microsoft documentation.
6. Remove sensitive details before sharing evidence.

## Limitations

- This is not a full vulnerability assessment.
- It does not test whether controls are configured correctly for a particular organization.
- Results depend on Windows version, permissions, hardware, and available PowerShell modules.
- A setting reported as enabled does not guarantee effective protection.
- Local Administrators membership can include service or management accounts; do not remove accounts based only on this report.

## Safety and privacy

The script is designed to be read-only. It does not change firewall rules, antivirus settings, encryption settings, accounts, or policies.

Never commit BitLocker recovery keys, passwords, tokens, private IP details that you consider sensitive, personal usernames, or unredacted system reports.
