# Security Policy

## Supported versions

Security fixes are released only for the latest version.

| Version | Supported          |
| ------- | ------------------ |
| 1.1.x   | :white_check_mark: |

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
- A copy of the account for another device needs both the random code and the account password to be read. The password is never sent, and the copy never replaces an existing account.
- The local database is encrypted with a key derived from the master password. The key is kept in the secure storage of the platform.
- The content of notes marked as encrypted has a second layer of encryption (AES-GCM).
- The account password is never stored: only its Argon2id hash is.
- A copy of the salt is kept next to the database. It is not a secret: without the master password it does not give the key.
- On Android the app does not appear in screenshots or in the recent apps, and copied contents are marked as sensitive.
- After 5 minutes without use, the app asks for the account password. The time can be changed or the lock turned off in the settings.
- In a backup, the database key is encrypted with the account password. Anyone who has both the backup and that password can read the data.

## Known limits

- The app cannot protect data on a device that is already compromised, or while a session is open on an unlocked device, before the automatic lock. The lock hides the pages, but does not close the database or remove its key from the memory.
- The account password protects the access to the app, not the database key. On a computer, a program that runs as the same user can ask the system keyring for the key and read the database, notes marked as encrypted included.
- After copying the account, the two devices have the same database key and passwords. If one is stolen, removing the app from the other does not protect the data.
- Deleting the account removes the files and the key, but does not overwrite the disk. What could be recovered is still encrypted. Backups are deleted only on request, and exported files never.
- Copied contents are removed from the clipboard after one minute, but a clipboard history, such as the one of Windows, can keep them. Titles are not removed.
- Backups of the first versions can contain the file `master-password.txt` with the key in plain text: delete them.
