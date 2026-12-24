# Security Policy

## Supported versions

Security fixes are released only for the latest version.

| Version | Supported          |
| ------- | ------------------ |
| 1.0.x   | :white_check_mark: |

## Reporting a vulnerability

Do not open a public issue for a security problem. Use
[private vulnerability reporting](../../security/advisories/new) on GitHub instead.

Please include:

- the version of the app and the operating system;
- the steps to reproduce the problem;
- what an attacker could obtain.

Never send real notes, passwords, backups or database files: use test data.

## How data is protected

- The app works offline and does not send the user's data to any server. It uses the network only for the transfer started by the user between two devices of the same local network, and to look for updates.
- Once a day the app asks GitHub for the latest version. GitHub sees the IP address of the device, as for any web page. The check can be turned off in the settings.
- On Android an update is installed only after the confirmation of the user, if it matches the SHA-256 digest published on GitHub and is signed with the same key as the installed app.
- Transfers, by file or Wi-Fi, are encrypted with a random code (Argon2id and AES-GCM). Anyone who has both the data and the code can read it.
- The local database is encrypted with a key derived from the master password. The key is kept in the secure storage of the platform.
- The content of notes marked as encrypted has a second layer of encryption (AES-GCM).
- The account password is never stored: only its Argon2id hash is.
- In a backup, the database key is encrypted with the account password. Anyone who has both the backup and that password can read the data.

## Known limits

- The app cannot protect data on a device that is already compromised, or while a session is open on an unlocked device.
- Copied text stays in the system clipboard until it is replaced.
