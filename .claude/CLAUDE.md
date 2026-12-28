# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Note Keeper is an offline, single-user Flutter app for storing notes and secrets in an encrypted local database. Targets are Android, Linux, macOS and Windows; web is not supported, even though a `web` folder exists. The functional spec is `../docs/README.md`; `../docs/SEQUENCE_DIAGRAMS.md` shows the main flows (Mermaid) and must follow changes to them. Documentation in the repository is in English.

## Commands

```bash
flutter pub get
flutter run -d linux                 # or another device id
flutter analyze
flutter test
flutter test test/notes_page_test.dart
flutter test test/notes_page_test.dart --plain-name 'group opens notes'
flutter build linux                  # or apk, macos, windows
```

To try the app never use the real data of the user: on Linux run `flutter build linux --debug`, then `./tool/run_isolated.sh [device]`, which keeps data, preferences and keyring in `~/note-keeper-test/<device>`.

Hive adapters are written by hand, so `../build-runner.sh` and `hive_ce_generator` currently have nothing to generate. The only generated code is `lib/l10n/app_localizations*.dart`: `flutter pub get` rebuilds it from the `.arb` files, so never edit it by hand.

## Project rules (from `../docs/README.md`)

- Update the documentation after every change.
- Add or update tests for widgets, services and repositories.
- Keep to the existing architecture.

## Architecture

`../lib/app` holds domain, persistence, services and state; `lib/features` holds pages and widgets.

**Dependency injection.** Everything is resolved through the global GetIt `locator` in `app/providers/app_provider.dart`, including from widgets. Services and repositories are declared as an `I*` abstract class plus implementation in the same file. Many registrations are async and ordered by `dependsOn`, so a new one must list what it needs. Startup order matters (`main.dart`): `DatabaseService.init()` → `configureLocators()` → `allReady()` → load settings → initialize backups → register `ThemeController` and `LocaleController`.

**State.** Plain `ChangeNotifier`s from the locator; the `provider` package is a dependency but unused. Categories and groups go through notifiers, while `NotesPage` and note search call repositories directly.

**Routing.** `app/providers/router_provider.dart` runs an async redirect on every navigation: no master password or no account → `/registration`; protected route without a valid session → `/login`. A route is protected only if listed in `routesAuthList`, matched by substring.

**Look.** `app/theme/app_theme.dart` holds colors, shapes and the bundled Roboto font: pages use the theme, never fixed colors. Reuse the shared widgets in `lib/features/widgets` (`ItemCard`, `SectionCard`, `AuthScaffold`, `AddButton`, `EmptyState`, `confirmDelete`).

**Icon.** `tool/build_icons.py` (Python, Pillow) draws the icon and writes every platform file: edit the script, never the images. The Linux window icon is loaded from `data/app_icon.png` next to the executable; the menu entry with the icon is created by `linux/packaging/install.sh`, and its file name must be `APPLICATION_ID`.

**Translations.** Every text shown to the user comes from `context.l10n` (`lib/l10n/l10n.dart`) and must be in both `app_en.arb` (the template) and `app_it.arb`. Services and repositories never return texts for the user: they throw typed exceptions that the page translates. `LocaleController` stores the chosen language; without a choice, the main device language is used, or English if it isn't available.

**Data model.** `UserProfile` → `NoteCategory` → `NoteGroups` → `Notes`, linked by id strings, with one Hive box per type. Repositories extend `BaseRepository<T>`, which opens the box as `db`. They signal validation failures (duplicate name, missing id) by returning `null` or `false` rather than throwing.

**Hive adapters.** They live beside each domain class and read and write fields positionally. `typeId`s 0–3 are taken. To stay compatible with existing databases, append new fields at the end and guard the read with `reader.availableBytes > 0`, as `NotesAdapter` does for `description`.

### Security model

- `StorageService` wraps the platform secure storage, which holds the master password, the Argon2 salt and the session JWT.
- The user chooses the master password during registration; only its Argon2id derivation is stored. Until then the Hive boxes stay closed (`late db` is unset): `RegistrationService` stores the key and opens all four repositories, and rolls both back on failure.
- The stored master password encrypts every Hive box (AES key = its SHA-256).
- The user password is stored in `UserProfile` as Argon2id(SHA-256(password)) using that salt.
- The session JWT is signed with a secret that includes the user password hash. `AccountService.fromToken` checks signature and expiry: never trust a token that was only decoded.
- Notes flagged `isEncrypted` are also AES-GCM encrypted with the master password, in the format `v1:<iv>:<ciphertext>`. `decryptContent` still accepts the older format without a prefix.
- `NoteRepository` returns encrypted content masked as `***`; plaintext comes only from `revealContent(id)`. When editing an encrypted note without revealing it, pass `preserveEncryptedContent: true`, otherwise the mask itself is saved as the content.

- The secure storage uses `resetOnError: false`: never turn it on, it would delete the database key. If the storage is not readable, `isAvailable` is false and its content is unknown, not empty. `RecoveryService` handles this case and the router sends to `/recovery` before the registration. Tests that build `MainApp` must register `IRecoveryService`.
- `StorageRecovery.kt` replaces an Android key that no longer works, and uses the names of the keystore entry and preferences of `flutter_secure_storage` 11: check them, on a device without and then with a screen lock, when the library is updated.
- `salt.txt`, next to the boxes, is a copy of the salt used to calculate the key again from the master password.
- `InactivityLock` (`lib/features/lock`), above the router, covers the protected pages after the time in the settings and keeps them alive behind it. `AutoLockService` also saves the last activity, so `endSessionIfTemporary` ends the session if the app was closed for too long. Tests that build `MainApp` must register `IAutoLockService` (`FakeAutoLock`).
- Copy secrets with `IClipboardService.copySecret`, not with `Clipboard`.
- App data locations depend on the platform identifiers (`ProductName` and `CompanyName` in `Runner.rc`, `APPLICATION_ID`, bundle id): changing them makes the database key unreachable.

### Backups

`BackupService` copies the Hive directory together with the salt (in `manifest.json`) and the master password, encrypted with the account's Argon2 password hash. Restoring needs the password of the account stored in the backup and also replaces the master password and salt, so it works on another device. Older backups have no salt and use SHA-256(password) as the key: they only work on the original device.

`createBackup` and `restoreBackup` close the Hive boxes and always reopen them through `openRepositories` (`app_provider.dart`). They must not overlap (`runExclusive`). A restore works on a copy (`.restoring`) and keeps the current database (`.previous`) until the key is saved; `DatabaseService.prepare` completes or undoes an interrupted one at startup. The automatic backup is checked at startup and every hour.

### Transfer between devices

`NetworkTransferService` moves the same encrypted content over plain HTTP in the local network: the sender runs the server while its dialog is open. Only pass it content from `TransferService.encryptItems` or `AccountCopyService.encryptAccount`, and keep it limited to private addresses.

`TransferService` exports selected items to a `.nktransfer` file and merges it on another device. `TransferEnvelope` encrypts it (Argon2id key from a random code), `TransferCodec` handles the format (UTC dates): increase its version when the format changes in an incompatible way. `ImportPlanner` decides what to add, replace, merge or rename without saving anything, so the page can show a preview first.

Repositories' `saveAll` is only for imports: it keeps ids and dates and skips the usual validation. `NoteRepository.saveAll` expects plaintext and encrypts it with the local key.

### Account copy

`AccountCopyService` copies the whole account to a device without one, as a `.nkaccount` file or over Wi-Fi: a `BackupService.writeSnapshot`, sealed with `TransferEnvelope`. `AccountCodec` accepts only known file names. `installSnapshot` never replaces an account and saves the key before the database, so an interruption leads back to the registration. The widgets are in `lib/features/account_copy`.

### Account deletion

`AccountDeletionService` runs inside `BackupService.runExclusive`: it moves the database to `.deleting`, resets the secure storage, then deletes the folder. An error undoes it, and `DatabaseService.prepare` completes an interrupted one. Backups and `.old_` databases go only on request. The widgets are in `lib/features/account_deletion`.

### Updates

`UpdateService` reads the latest GitHub release and, on Android, installs its package; `UpdatePlatform` holds what differs between platforms and `UpdateInstaller.kt` calls the Android `PackageInstaller`. Download addresses are built from the repository name, never taken from the answer. The installed version comes from `pubspec.yaml`, bundled as an asset. `HomePage` offers the update, so tests that build it must register `IUpdateService` (`FakeUpdates` in `update_dialog_test.dart`). Package names are set in `release.yml`: change them in both places.

## Documentation site

`site/` holds the user and developer guides in plain HTML, Italian at the root and English in `site/en`: always update both. They are published on GitHub Pages by `.github/workflows/pages.yml` on pushes to `main`. `tool/build_site.sh` assembles it in `build/site`, adding the fonts from `assets/fonts`. After a change to the interface, recreate the screenshots with `flutter test tool/screenshots_test.dart`, which uses fakes from `test/`.

## Test conventions

Tests use handwritten fakes (`implements` plus `noSuchMethod`), not a mocking library. Several are shared by importing them from other test files, such as `FakeAccountService` from `groups_page_test.dart` and `NotesBox` from `notes_repository_test.dart`. Widget tests register fakes in the global `locator` and must call `locator.reset()` in teardown. Every `MaterialApp` in a test needs `localizationsDelegates` and `supportedLocales` from `AppLocalizations`; tests that build `MainApp` must also register `LocaleController`.

## TODO

Read and keep the file `./note-keeper-todo.md updated`. It contains everything that needs to be done when work resumes.
