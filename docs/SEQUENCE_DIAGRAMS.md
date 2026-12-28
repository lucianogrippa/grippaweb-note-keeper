# Sequence diagrams

These diagrams show how Note Keeper handles its main use cases. The rules behind them are in the [functional specification](README.md).

- [Startup and access](#startup-and-access)
- [Automatic lock](#automatic-lock)
- [Recovery](#recovery)
- [Registration](#registration)
- [Login](#login)
- [Encrypted notes](#encrypted-notes)
- [Backup](#backup)
- [Restore](#restore)
- [Transfer with a file](#transfer-with-a-file)
- [Transfer over Wi-Fi](#transfer-over-wi-fi)
- [Import](#import)
- [Account copy](#account-copy)
- [Account deletion](#account-deletion)
- [Update](#update)

Some names are shortened: "Secure storage" is `StorageService`, which wraps the secure storage of the platform, and "Database" is the Hive database with its repositories. The "database key" is the key derived from the master password.

## Startup and access

The router repeats these checks every time the page changes.

```mermaid
sequenceDiagram
    actor User
    participant Router
    participant Account as AccountService
    participant Storage as Secure storage
    participant DB as Database

    User->>Router: Open a page
    Router->>Storage: Is there a database key?
    alt Storage not readable, or a database without its key
        Router-->>User: Recovery page
    else No key and no database (first launch)
        Router-->>User: Registration page
    else Key found
        Router->>Account: Is there an account?
        Account->>DB: Count the accounts
        alt No account
            Router-->>User: Registration page
        else Account found
            Router->>Account: Check the session
            Account->>Storage: Load the session token
            Account->>DB: Load the account and its password hash
            Account->>Account: Check expiry and signature
            alt Valid session, or page that is not protected
                Router-->>User: Requested page
            else No valid session
                Router-->>User: Login page
            end
        end
    end
```

## Automatic lock

```mermaid
sequenceDiagram
    actor User
    participant Lock as InactivityLock
    participant Service as AutoLockService
    participant Account as AccountService

    loop While the app is used
        User->>Lock: Touch, key, mouse or typed text
        Lock->>Service: Record the activity
    end
    Note over Lock,Service: Every 5 seconds the time of the last activity is saved
    Lock->>Service: Has the time of the settings passed?
    Lock-->>User: Hide the pages and ask for the password
    User->>Lock: Account password
    Lock->>Account: Check the session and the password
    alt Correct
        Lock-->>User: Pages as they were
    else Wrong password
        Lock-->>User: Error, still locked
    else Session expired, or logout
        Lock->>Account: Log out
        Lock-->>User: Login page
    end
```

If the app was closed, `AccountService` compares the saved time at the next start and ends the session when needed.

## Recovery

```mermaid
sequenceDiagram
    actor User
    participant Page as Recovery page
    participant Recovery as RecoveryService
    participant Storage as Secure storage
    participant DB as Database

    alt Try again
        User->>Page: Try again
        Page->>Recovery: Retry
        Recovery->>Storage: Read the key again
        Recovery->>DB: If there is a key, open the boxes
    else Master password
        User->>Page: Master password
        Page->>Recovery: Recover
        Recovery->>DB: Read the copy of the salt
        Recovery->>Recovery: Derive the key
        Recovery->>DB: Does the key open the profile?
        alt Wrong master password
            Page-->>User: Error, nothing has changed
        else Correct
            Recovery->>Storage: Delete everything, then store the salt and the key
            Recovery->>DB: Open the boxes
            Page-->>User: Login page
        end
    else Start over
        User->>Page: Start over and confirm
        Recovery->>Storage: Delete everything
        Recovery->>DB: Move the database to another folder
        Page-->>User: Registration page
    end
```

## Registration

```mermaid
sequenceDiagram
    actor User
    participant Page as Registration page
    participant Registration as RegistrationService
    participant Storage as Secure storage
    participant DB as Database

    User->>Page: Profile, password and master password
    Page->>Page: Validate the fields
    Page->>Registration: Register the account
    Registration->>DB: Set aside a database with a profile, delete an empty one
    Registration->>Storage: Store the master password
    Storage->>Storage: Derive the key (SHA-256, then Argon2id with the salt)
    Note over Storage: Only the derived key is saved
    Registration->>DB: Open the boxes, encrypted with the key
    Registration->>DB: Save a copy of the salt
    Registration->>DB: Create the account with the password hash
    alt Success
        Registration-->>Page: Account created
        Page-->>User: Login page
    else A step fails
        Registration->>DB: Delete the database
        Registration->>Storage: Remove the key
        Page-->>User: Error, the registration can be repeated
    end
```

## Login

```mermaid
sequenceDiagram
    actor User
    participant Page as Login page
    participant Account as AccountService
    participant Storage as Secure storage
    participant DB as Database

    User->>Page: Email and password
    Page->>Account: Log in
    Account->>DB: Load the account and its password hash
    Account->>Account: Derive the hash of the typed password
    alt The hashes match
        Account->>Storage: Save a signed token with its expiry
        Page-->>User: Categories
    else Wrong email or password
        Page-->>User: Invalid credentials
    end
    Note over Account,Storage: With "Login at every start" the token is removed at the next launch
```

## Encrypted notes

The repository never returns encrypted content with the list of notes: it is replaced by a mask.

```mermaid
sequenceDiagram
    actor User
    participant Page as Notes page
    participant Notes as NoteRepository
    participant Storage as Secure storage
    participant DB as Database

    rect rgba(67, 85, 185, 0.12)
        Note over User,DB: Save
        User->>Page: Write a note and turn on "Encrypt note"
        Page->>Notes: Create the note
        Notes->>Storage: Load the database key
        Notes->>Notes: Encrypt the content (AES-GCM, random IV)
        Notes->>DB: Save the note
        Notes-->>Page: Note with masked content
    end

    rect rgba(67, 85, 185, 0.12)
        Note over User,DB: Show
        User->>Page: Tap the eye icon
        Page->>Page: Check the session and the owner of the note
        Page->>Notes: Reveal the content
        Notes->>DB: Load the note
        Notes->>Storage: Load the database key
        Notes->>Notes: Decrypt the content
        Notes-->>Page: Plain text, kept only in memory
        Page-->>User: Content
    end
```

## Backup

An automatic backup follows the same steps, without the password request. It is checked at startup and every hour, and runs if at least 24 hours have passed since the previous one.

```mermaid
sequenceDiagram
    actor User
    participant Page as Settings page
    participant Account as AccountService
    participant Backup as BackupService
    participant Storage as Secure storage
    participant DB as Database
    participant Folder as Backup folder

    User->>Page: Create backup, with the current password
    Page->>Account: Check the password
    alt Wrong password
        Page-->>User: Invalid password
    else Correct password
        Page->>Backup: Create the backup
        Backup->>DB: Load the password hash
        Backup->>Storage: Load the database key and the salt
        Backup->>DB: Close the boxes
        Backup->>Folder: Copy the encrypted database files
        Backup->>DB: Open the boxes again
        Backup->>Folder: Write the database key, encrypted with the password hash
        Backup->>Folder: Write the manifest with date, mode and salt
        alt A copy or write fails
            Backup->>Folder: Delete the incomplete backup
            Page-->>User: Error
        else Success
            Backup->>Folder: Delete expired backups
            Page-->>User: Backup created
        end
    end
```

## Restore

Restoring replaces all data, profile included. It also works on another device, because the backup contains the salt and the encrypted database key.

```mermaid
sequenceDiagram
    actor User
    participant Page as Settings page
    participant Backup as BackupService
    participant Folder as Backup folder
    participant DB as Database
    participant Storage as Secure storage
    participant Auth as AuthNotifier

    User->>Page: Choose a backup and type its password
    Page->>Backup: Restore the backup
    Backup->>Folder: Read the salt and the encrypted database key
    Backup->>Backup: Derive the hash of the password with that salt
    Backup->>Backup: Decrypt the database key
    alt Wrong password
        Backup-->>Page: Error, nothing has changed
        Page-->>User: Invalid password
    else Correct password
        Backup->>Folder: Copy the backup to a temporary folder
        Backup->>DB: Close the boxes
        Backup->>Backup: Check that the key opens the copy
        Backup->>DB: Put the copy in place of the database, which is kept
        Backup->>Storage: Replace the salt and the database key
        Note over Backup,Storage: If a step fails, the previous database, key and salt come back
        Backup->>DB: Delete the previous database
        Backup->>DB: Open the boxes again
        Page->>Auth: Check the session
        alt The session is still valid
            Page-->>User: Backup restored
        else The account has a different email or password
            Auth->>Storage: Remove the session token
            Page-->>User: Login page
        end
    end
```

## Transfer with a file

Note Keeper has no synchronization: the user chooses what to send, and deletions are not transferred. The data moves between the devices without a server.

```mermaid
sequenceDiagram
    actor User
    participant PageA as Transfer page (device A)
    participant TransferA as TransferService (device A)
    participant File as .nktransfer file
    participant PageB as Transfer page (device B)

    User->>PageA: Select the items and type the current password
    PageA->>PageA: Check the session and the password
    User->>PageA: Choose the folder
    PageA->>TransferA: Export the items
    TransferA->>TransferA: Decrypt the encrypted notes
    TransferA->>TransferA: Create a random code
    TransferA->>TransferA: Encrypt everything (Argon2id key from the code, AES-GCM)
    TransferA->>File: Write the file
    PageA-->>User: Code, shown only once
    User->>File: Move the file to device B
    User->>PageB: Choose the file and type the code
    Note over PageB: Continues with the import
```

## Transfer over Wi-Fi

The connection is plain HTTP, but the content is already encrypted as in the file. The code never travels over the network.

```mermaid
sequenceDiagram
    actor User
    participant PageA as Transfer page (device A)
    participant NetworkA as NetworkTransferService (device A)
    participant NetworkB as NetworkTransferService (device B)
    participant PageB as Transfer page (device B)

    User->>PageA: Select the items and type the current password
    PageA->>PageA: Check the password and encrypt the items with a random code
    PageA->>NetworkA: Share the encrypted content
    NetworkA->>NetworkA: Open port 47821, or another one if it is in use
    PageA-->>User: Address and code
    User->>PageB: Type the address and the code
    PageB->>NetworkB: Receive from the address
    NetworkB->>NetworkB: Accept only local addresses
    NetworkB->>NetworkA: GET /transfer
    alt Request from the local network, in time
        NetworkA-->>NetworkB: Encrypted content
        NetworkA-->>PageA: Delivered
        NetworkB-->>PageB: Encrypted content
        Note over PageB: Continues with the import
    else Dialog closed, 10 minutes passed or network blocked
        NetworkB-->>PageB: Device unreachable
        PageB-->>User: Error, the transfer can be repeated
    end
    User->>PageA: Close the dialog
    PageA->>NetworkA: Close the port
```

## Import

The import is the same for a file and for Wi-Fi. Nothing is saved before the confirmation.

```mermaid
sequenceDiagram
    actor User
    participant Page as Transfer page (device B)
    participant Transfer as TransferService
    participant Planner as ImportPlanner
    participant DB as Database

    Page->>Transfer: Prepare the import with the content and the code
    Transfer->>Transfer: Derive the key from the code and decrypt
    alt Wrong code or damaged data
        Transfer-->>Page: Error
        Page-->>User: Nothing is imported
    else Decrypted
        Transfer->>DB: Load the local items
        Transfer->>Planner: Compare the received items with the local ones
        Note over Planner: Same id: the most recent version wins<br/>Same name: categories and groups are merged<br/>Title already used: the new note is renamed
        Planner-->>Page: Import plan
        Page-->>User: Preview of the changes
        opt The user confirms
            Page->>Transfer: Apply the plan
            Transfer->>DB: Save categories, then groups, then notes
            Note over Transfer,DB: Encrypted notes are encrypted again with the key of this device
            Page-->>User: Import completed
        end
    end
```

## Account copy

The whole account goes to a device where there is none. The file and the Wi-Fi connection work as in the transfer: here they are shown as one step.

```mermaid
sequenceDiagram
    actor User
    participant PageA as Settings page (device A)
    participant CopyA as AccountCopyService (device A)
    participant BackupA as BackupService (device A)
    participant PageB as Registration page (device B)
    participant CopyB as AccountCopyService (device B)
    participant BackupB as BackupService (device B)
    participant StoreB as Database and secure storage (device B)

    User->>PageA: Choose file or Wi-Fi and type the current password
    PageA->>PageA: Check the password
    PageA->>CopyA: Encrypt the account
    CopyA->>BackupA: Write a snapshot in a temporary folder
    Note over BackupA: Database, salt and database key,<br/>encrypted with the hash of the password
    CopyA->>CopyA: Encrypt the files with a random code
    CopyA->>CopyA: Delete the temporary folder
    PageA-->>User: Code, and address for Wi-Fi
    User->>PageB: "I already have an account"
    CopyA-->>PageB: Encrypted content, by file or Wi-Fi
    User->>PageB: Type the code and the account password
    PageB->>CopyB: Install the account
    CopyB->>CopyB: Decrypt with the code and check the names of the files
    CopyB->>BackupB: Install the snapshot
    alt An account exists, or the code or the password is wrong
        BackupB-->>PageB: Error, nothing has changed
    else Accepted
        BackupB->>BackupB: Check that the key opens the database
        BackupB->>StoreB: Save the salt and the key, then the database
        Note over BackupB,StoreB: If a step fails, the device returns to the registration
        PageB-->>User: Login page
    end
```

## Account deletion

```mermaid
sequenceDiagram
    actor User
    participant Page as Settings page
    participant Deletion as AccountDeletionService
    participant Backup as BackupService
    participant DB as Database
    participant Storage as Secure storage

    User->>Page: Delete the account
    Page-->>User: Random code
    User->>Page: Type the code and the current password
    Page->>Deletion: Delete the account
    Deletion->>Backup: Prevent backups and restores
    Deletion->>Deletion: Check the password
    alt Wrong password
        Deletion-->>Page: Error, nothing has changed
    else Correct password
        opt The user chose to delete the copies too
            Deletion->>Backup: Delete the backups
            Deletion->>DB: Delete the databases set aside
        end
        Deletion->>DB: Close the boxes and move the database
        Deletion->>Storage: Delete the key, the salt and the session
        Note over Deletion,Storage: If a step fails, database, key and salt come back
        Deletion->>DB: Delete the moved database
        Page-->>User: Registration page
    end
```

## Update

The check starts when the page of the categories opens, at most once a day. Without a connection nothing is shown.

```mermaid
sequenceDiagram
    actor User
    participant Page as Categories page
    participant Update as UpdateService
    participant GitHub
    participant Backup as BackupService
    participant System as Android or browser

    Page->>Update: Is there an update to offer?
    opt Check turned on, and a day has passed
        Update->>GitHub: Latest published release
        GitHub-->>Update: Version, notes and packages
    end
    opt Newer version
        Update-->>Page: Update
        Page-->>User: Version and release notes
        alt Later
            User->>Page: Later
            Page->>Update: Offer it again after a day
        else Update, on Android
            User->>Page: Update
            Page->>Update: Install
            Update->>GitHub: Download the package
            Update->>Update: Check size and SHA-256 digest
            Update->>Backup: Create a backup
            Update->>System: Install the package
            System-->>User: Confirmation
            Note over System: Checks the signature, then closes and replaces the app
        else Open the download page, on the other platforms
            User->>Page: Open the download page
            Page->>System: Open the page in the browser
        end
    end
```
