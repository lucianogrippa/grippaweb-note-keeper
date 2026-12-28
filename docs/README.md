# Functional specification

Note Keeper stores information (called "notes" for simplicity) about accounts, subscriptions, contracts and similar topics, in a safe and organized way.

The application:

- can be installed on Android, Linux, macOS and Windows, but does not run in a browser or on iOS. The macOS version must be built from the source code: there is no package and no automatic build;
- has a single code base, to make maintenance easier;
- works offline: only the check for updates, which can be turned off, uses the internet;
- has a single user;
- has a local database, and stores only the profile data needed to protect the content (first name, last name, email and password);
- never stores the master password or the user password in plain text. The key derived from the master password is kept on the device, the hash of the user password in the database.

The [sequence diagrams](SEQUENCE_DIAGRAMS.md) show the main use cases step by step.

## Categories, groups and notes

Each note belongs to one group, which describes its use. Each group belongs to one category. For example, the card PIN, the mobile token and the branch address belong to the group of a bank, and that group belongs to the category "Banks and finance":

```text
Banks and finance
└── Example Bank
    ├── Mobile token
    ├── Card PIN
    └── Branch address
```

The user creates categories, with a name and a description, and groups, with only a name. The first page lists the categories. Selecting a category shows its groups, and selecting a group shows its notes. Categories, groups and notes show the date of their last change.

Notes are shown as cards with a title, a short description (at most 255 characters) and the content. The user decides whether to encrypt the content of each note:

- unencrypted content is visible in the card;
- encrypted content is hidden, and is decrypted and shown only after a tap on the eye icon.

The user can copy the title or the content, and can search notes from the pages of categories, groups and notes. The search covers the title, the description and the content, if it is not encrypted.

The copied content is removed from the clipboard after one minute, if it is still there. If the app cannot read the clipboard at that moment, it removes it when the user comes back. If the app is closed before, the content stays. On Android the content is also marked as sensitive, and the app does not appear in screenshots or in the preview of the recent apps.

## Backup

The user can back up the database together with its key, and restore a backup. The history keeps backups for 30 days: the settings can change this period or remove the limit.

- To restore, the user chooses the latest backup or one from the history.
- Automatic backup can be turned on in the settings and runs every day. The app checks whether it is due at startup and then every hour.

Each backup contains the database, its key and the salt. The key is encrypted with the Argon2 hash of the user password, so restoring needs the password of the profile stored in the backup.
A backup can also be restored on another device: it replaces all data, profile included. If the restored profile has a different email or password, the app asks for a new login.
Backups created by earlier versions do not contain the salt: they can only be restored on the original device.

The app first copies the backup to a temporary folder and checks that its key opens it. Only then does it replace the current database, which is kept until the end: if something fails, or the app is closed halfway, the previous data comes back.

## Recovery

If there is a database but its key cannot be read, the app shows the recovery page instead of the registration. This happens when the system keyring is locked, or when Android invalidates its keys, for example because the screen lock was removed. The page offers to:

- try again, which reads the secure storage once more;
- enter the master password, from which the key is calculated again. This needs the copy of the salt that the app keeps next to the database, from the first start with this version;
- start over with a new registration. The database is not deleted: it is moved to a folder ending with `.old_<date>_<time>`, next to the original one.

On Android the key is protected by the screen lock. Without one the system can refuse to create it: in that case the page asks the user to set a PIN, a pattern or a password, also at first launch. Removing the screen lock makes the key unusable: after setting a new one, the master password is needed.

## Transfer between devices

The user can send categories, groups and notes to another device with an encrypted file or over Wi-Fi. The feature is in the settings, under "Transfer between devices". Unlike restoring a backup, importing adds and updates data without replacing what is already there.

To export to a file:

- the user selects one or more categories, groups or notes, enters the current password and chooses a folder;
- the app creates a `.nktransfer` file and shows the code that opens it. The code is random, is shown only once and must not be sent together with the file;
- a note is always exported with the name of its group and category.

To send over Wi-Fi, with both devices on the same network:

- the sender selects the items, chooses "Send via Wi-Fi" and enters the current password. The app shows an address and a code;
- the receiver chooses "Receive via Wi-Fi" and enters the address and the code;
- the data is available while the sender's dialog is open, for at most 10 minutes.

Data goes directly from one device to the other, already encrypted as in the file, without external servers. The app only accepts addresses of the local network.
The sender receives the connection on TCP port 47821. If that port is in use, the app uses another one and shows it in the address. If a firewall blocks the port, it must be opened on the sending device. Some networks, such as guest networks, do not let devices communicate with each other: in that case, use the file.

To import:

- the user chooses the file and enters the code, or receives the data over Wi-Fi;
- the app shows a preview and saves the data only after confirmation;
- the data is linked to the profile of the device, and encrypted notes are encrypted again with its key. The two profiles can be different.

Import rules:

- an item that already exists (same identifier) is updated only if the imported version is more recent. The comparison uses the date of the last change, so the clocks of the devices must be correct;
- different categories and groups with the same name are merged;
- a new note whose title is already used in the group is renamed, for example "PIN (2)";
- deletions are not transferred: this is a transfer, not a synchronization.

The content is encrypted with AES-GCM. The key is derived from the code with Argon2id and a random salt stored with the data.

## Copying the account to another device

The user can use the same account on a second device, with the same passwords and all the notes. Unlike the transfer, the copy also contains the profile and the database key. Afterwards the two devices are independent: changes do not pass from one to the other.

On the device with the account:

- the user opens the settings, section "Copy the account to another device", and chooses a file or Wi-Fi;
- the app asks for the current password, then shows a random code and, for Wi-Fi, the address. The file has the extension `.nkaccount`.

On the new device:

- in the registration page the user chooses "I already have an account", then receives the data over Wi-Fi or opens the file, and enters the code;
- the app asks for the password of the account, checks everything, saves the data and opens the login page.

Rules:

- two protections are needed to read the data: the code opens the package, and the account password opens the database key inside. The password is never sent, and the code must not be sent together with the file;
- Wi-Fi has the same limits as the transfer: local network only, dialog open, at most 10 minutes;
- the whole account is copied. The settings, such as language and automatic lock, and the session are not;
- the copy is refused if the new device already has an account: nothing is ever replaced;
- if a step fails, the new device returns to the registration and the copy can be repeated. If the app is closed halfway, the registration is shown again;
- the master password stays the same, so the [recovery](#recovery) also works on the new device;
- a file of notes cannot be used as an account, nor the opposite. The package can be at most 64 MB.

The two devices have the same database key. If one is stolen, removing the app from the other does not protect the data.

## Deleting the account

The last section of the settings deletes the account from the device. To avoid mistakes, the user must type a random code shown in the dialog and the current password: the button stays disabled until the code matches.

- The profile, all the notes, the database key, the salt and the session are deleted, and the app returns to the registration. This cannot be undone.
- Backups and the databases set aside by a [new start](#recovery) are deleted only if the user turns on the option, which is off by default. Only the backups in the folder chosen in the settings are deleted.
- The settings, such as language and theme, stay. Other devices with a copy of the account, and exported files, are not changed.
- If a step fails, the account stays as it was. Backups are deleted first: those already deleted do not come back.
- If the app is closed halfway, the deletion is completed at the next start.

## Updates

Once a day the app asks GitHub for the latest published version. If it is newer than the installed one, the page of the categories offers it, with its release notes. "Later" offers it again after a day.

- On Android, "Update" downloads the package, checks it, creates a backup and asks the system to install it. Android always asks the user to confirm and, the first time, to allow the app to install packages. At the end the user opens the app again.
- On the other platforms the button opens the download page of the new version, and the user installs it by hand.
- The package is installed only if its size and its SHA-256 digest are those published on GitHub, and if the backup succeeds. Android also refuses a package signed with another key.
- Drafts, pre-releases and tags that are not a plain version, such as `v1.1.0-beta`, are ignored.
- Without a connection nothing is shown, and the check is repeated after at least one hour.

The settings show the installed version, turn the automatic check off (it is on by default) and look for an update immediately. GitHub receives only a normal web request, with the IP address of the device: no data of the user is sent.

## Languages

The available languages are English and Italian. The user chooses the language in the settings and the change is immediate. By default the app uses the main language of the device, or English if it is not available.
Categories, groups and notes written by the user are not translated.

To add a language:

- create `lib/l10n/app_<code>.arb` with the same texts as `app_en.arb`, including `languageName` (the name of the language shown in the settings);
- run `flutter pub get`, which generates the code;
- for macOS, add the code to `CFBundleLocalizations` in `macos/Runner/Info.plist`.

## Look

The interface uses the Roboto font, bundled with the app: it looks the same on every platform, even offline. The user can choose a light theme, a dark theme or the one of the system.
The button that adds a category, a group or a note is at the bottom right of its page.

The application icon is a sheet with a padlock. `tool/build_icons.py` draws it and creates the files for every platform and for the site: to change the icon, edit the script instead of the single images. It requires Python 3 and the Pillow library.

## Registration and login

At startup the application checks whether the key derived from the master password is in the secure storage of the device, and whether the user profile exists in the database.

If there is a database without its key, the application shows the [recovery page](#recovery). If the key (first launch) or the profile is missing, it shows the registration form. The application never generates the master password: the user chooses it. The page also offers "I already have an account", to [copy it from another device](#copying-the-account-to-another-device). The form asks for:

- first name, last name, email, password and its confirmation;
- master password and its confirmation.

Before saving, the form checks that:

- the fields are filled in, without the characters `<`, `>`, `{` and `}`, and the email has a valid format;
- the password and the master password have at least 8 characters, with an uppercase letter, a lowercase letter, a number and a special character;
- the master password is different from the user password;
- the confirmations match.

When saving, the application:

- replaces any database left without a user profile. If the database contains a profile, it is moved to another folder instead of being deleted;
- derives a key from the master password (SHA-256, then [Argon2](https://en.wikipedia.org/wiki/Argon2)) and stores only the key in the secure storage, never the master password in plain text;
- creates the database encrypted with this key;
- creates the user profile in the database.

If a step fails, the database and the key are removed and the user can repeat the registration.
The master password is requested only during registration. At the following launches the application reads the key from the secure storage.

If the user profile exists:

- without a valid session, the app shows the login form (email and password). The login creates a token valid for 30 days: the duration can be changed in the settings. With "Login at every start" the session ends when the app is closed. The token is signed with a secret that includes the hash of the user password: if the token is modified, the app asks for a new login;
- if the secure storage contains a valid token, the app opens the page of the categories.

### Automatic lock

If the app is not used for 5 minutes, it hides the pages and asks for the account password. The time can be changed in the settings, from 1 minute to 1 hour, or the lock can be turned off.

- Touches, keys, mouse movements and typed text count as use. The time also passes while the app is in the background or the device is suspended.
- The pages stay open behind the lock: after the password the user finds unsaved text and open dialogs as they were. A transfer or a backup in progress continues.
- If the app is closed and opened again after that time, the session ends and the app shows the login form. This also happens at the first start with the version that adds the lock.
- The lock page also allows the user to log out. In this case unsaved text is lost.

## Project structure

The project is written in Dart with Flutter. The source code is in [lib](../lib).

[app](../lib/app) contains the business logic, the domain and the persistence:

- [domain](../lib/app/domain): the domain classes and their database adapters
- [localization](../lib/app/localization): the choice of the language
- [notifiers](../lib/app/notifiers): the classes that hold a state and notify its changes
- [providers](../lib/app/providers): the configuration of the GetIt locator and of the router
- [repositories](../lib/app/repositories): the persistence in the Hive database
- [services](../lib/app/services): the services
- [theme](../lib/app/theme): the theme (colors, shapes and font) and its selection

[features](../lib/features) contains the pages and the widgets of the interface:

- [account_copy](../lib/features/account_copy): the copy of the account to another device, in the settings and in the registration
- [account_deletion](../lib/features/account_deletion): the deletion of the account, in the settings
- [common](../lib/features/common): the overlay shown while loading
- [home](../lib/features/home): the layout, the search and the pages of categories, groups and notes
- [login](../lib/features/login): the login page
- [lock](../lib/features/lock): the automatic lock and its page
- [recovery](../lib/features/recovery): the page shown when the database key cannot be read
- [registration](../lib/features/registration): the registration page
- [settings](../lib/features/settings): the settings page
- [transfer](../lib/features/transfer): the export and import between devices
- [update](../lib/features/update): the dialog that offers a new version
- [widgets](../lib/features/widgets): the widgets shared by several pages, such as cards, sections and the confirmation of a deletion

[test](../test) contains the unit tests and the widget tests.

[site](../site) contains the user guide and the developer guide published on GitHub Pages, in Italian and, in [site/en](../site/en), in English. `tool/build_site.sh` prepares the site in `build/site`. The screenshots are recreated, with invented data, by `flutter test tool/screenshots_test.dart`.

## Dependencies

The main packages are:

- [go_router](https://pub.dev/packages/go_router) for routing
- [get_it](https://pub.dev/packages/get_it) for dependency injection
- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) for the database key, the salt and the session token
- [hive_ce](https://pub.dev/packages/hive_ce) for the local database
- [argon2](https://pub.dev/packages/argon2) for deriving keys from the passwords
- [encrypt](https://pub.dev/packages/encrypt) for the encryption of notes and transfers
- [shared_preferences](https://pub.dev/packages/shared_preferences) for the preferences of the application

## Release

[RELEASE.md](RELEASE.md) describes how to sign, check and publish a version.

## License

The project uses the [PolyForm Noncommercial License 1.0.0](../LICENSE.md): noncommercial use is free, commercial use needs permission from the author, as explained in the [README](../README.md#license). The Linux and Windows packages include the license file.

## Project rules

- Update the documentation after every change, including both languages of the guides in `site`, and the screenshots if the interface changes.
- Add or update the tests for widgets, services and repositories.
- Keep to the existing architecture.
