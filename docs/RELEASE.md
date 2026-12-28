# Release procedure

This guide explains how to prepare, sign and check a new version of Note Keeper.
Run the commands from the root folder of the project, in the default Linux terminal unless stated otherwise.

- [Initial setup](#initial-setup): done only once.
- [Releasing a version](#releasing-a-version): repeated for every release.
- [Moving from the debug signature](#moving-from-the-debug-signature): only for those who already installed a test version on Android.
- [Platform notes](#platform-notes)
- [Common problems](#common-problems)

## Initial setup

### 1. Create the Android key

Android accepts an update only if it is signed with the same key as the installed version.

First check that the key does not already exist:

```bash
ls -l ~/note-keeper.jks
```

If the file exists, do not create another one and go to step 2. Otherwise create the key:

```bash
keytool -genkeypair -v -keystore ~/note-keeper.jks -alias note-keeper -keyalg RSA -keysize 4096 -validity 10000
```

The command asks for a password and some details, such as name and organization. These details will be visible in the certificate of the app.

Restrict access to the file:

```bash
chmod 600 ~/note-keeper.jks
```

Check: the following command asks for the password and must show the alias `note-keeper`.

```bash
keytool -list -keystore ~/note-keeper.jks
```

> **Important:** keep several copies of the key and of the password, in safe places outside the repository. If the key is lost, the apps already installed can no longer be updated.

### 2. Configure signing

Create the file `android/key.properties` with a text editor:

```properties
storeFile=/home/<user>/note-keeper.jks
storePassword=<password>
keyAlias=note-keeper
keyPassword=<password>
```

- `storeFile` must be an absolute path. The `~` symbol does not work.
- With the key created in step 1, `storePassword` and `keyPassword` are the same.
- If the password contains the character `\`, write it twice: `\\`.

Restrict access to the file:

```bash
chmod 600 android/key.properties
```

Check: git must ignore the file. The command must show a line that ends with `android/key.properties`.

```bash
git check-ignore -v android/key.properties
```

> **Important:** never put the key or the passwords in the repository, in chats or in issues.

### 3. Configure GitHub

1. Open the repository on GitHub, then `Settings` and the section about security.
2. Turn on `Private vulnerability reporting`. The link in `SECURITY.md` needs it.
3. After the first push, open the `Actions` tab and check that the `CI` workflow ended without errors.
4. Open `Settings`, then `Pages`, and choose `GitHub Actions` as `Source`. The `Pages` workflow needs it to publish the site, at every push to `main` that changes it.
5. If the `Pages` workflow had already failed, run it again from the `Actions` tab. Then check that https://lucianogrippa.github.io/grippaweb-note-keeper/ opens.

### 4. Configure signing on GitHub

The `Release` workflow signs the Android package with the key of step 1. The key is stored in the encrypted secrets of an environment that only the tags `v*` can use.

> **Important:** whoever controls the GitHub account can use the key. Turn on two-factor authentication.

1. On GitHub open `Settings`, then `Environments`, press `New environment` and name it `release`.
2. Select `Required reviewers`, add your own account and leave `Prevent self-review` off. Save the protection rules.
3. In `Deployment branches and tags` choose `Selected branches and tags` and add a rule of type **tag** with the pattern `v*`.
4. Convert the key to text, in a file that only you can read:

   ```bash
   (umask 077 && base64 -w0 ~/note-keeper.jks > ~/note-keeper.b64)
   ```

5. In `Environment secrets` add these two secrets:

   | Name | Value |
   | --- | --- |
   | `ANDROID_KEYSTORE_BASE64` | The whole content of `~/note-keeper.b64` |
   | `ANDROID_KEYSTORE_PASSWORD` | The password of the key, exactly as typed: here `\` is not doubled |

6. Delete the temporary file:

   ```bash
   rm ~/note-keeper.b64
   ```

Check: the `release` environment lists both secrets, the reviewer and the tag rule. Add them to the environment, not to the secrets of the repository, which every workflow can read.

## Releasing a version

### 1. Update the version

In `pubspec.yaml` change the `version` line, for example from `1.0.0+1` to `1.0.1+2`:

- the part before the `+` is the version shown to the user;
- the number after the `+` must increase at every release, otherwise Android rejects the update.

If the major or minor version changes, also update the table in `SECURITY.md`.

### 2. Run the checks

```bash
flutter pub get
```

```bash
flutter analyze
```

Expected result: `No issues found!`

```bash
flutter test
```

Expected result: `All tests passed!`

GitHub Actions (`.github/workflows/ci.yml`) runs the same checks at every push to `develop` and `main` and for every pull request.
After a push to `main` it also tries the Android, Linux and Windows builds, unless only the documentation, the site or the scripts in `tool` have changed. These builds are only a check: they are not signed and are not published. The macOS build is turned off, because the releases do not include it: try it by hand on a Mac.

Pull requests do not run the builds. To try them before merging, open the `Actions` tab, choose the `CI` workflow, press `Run workflow` and select the branch.

### 3. Create the packages

Each desktop platform must be built on its own operating system.

| Platform | Where | Command | Result |
| --- | --- | --- | --- |
| Android | Linux, macOS or Windows | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` |
| Linux | Linux | `flutter build linux --release` | `build/linux/x64/release/bundle/` |
| macOS | macOS | `flutter build macos --release` | `build/macos/Build/Products/Release/` |
| Windows | Windows, PowerShell | `flutter build windows --release` | `build\windows\x64\runner\Release\` |

For Linux and Windows, distribute the whole folder, not only the executable.

A Linux executable cannot contain an icon. The folder includes `install.sh` and `uninstall.sh` (from `linux/packaging`), which add the app with its icon to the applications menu of the user, or remove it.

The Linux, Windows and Android packages do not have to be built by hand: the `Release` workflow (`.github/workflows/release.yml`) creates them when a tag is pushed, see [Publish](#6-publish).

### 4. Check the Android signature

Replace `<version>` with a version found in `~/Android/sdk/build-tools`:

```bash
~/Android/sdk/build-tools/<version>/apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

The certificate must contain the details entered when the key was created. If `DOES NOT VERIFY` appears, the package is not signed: check `android/key.properties`.

### 5. Try it on a device

Connect a phone with USB debugging turned on and install the package:

```bash
~/Android/sdk/platform-tools/adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Expected result: `Success`. Then check, using only test data:

- [ ] registration, logout and login;
- [ ] creating and editing categories, groups and notes;
- [ ] encrypted note: the content is hidden and can be shown;
- [ ] search and copy to the clipboard;
- [ ] changing the language and the theme;
- [ ] choosing the backup folder;
- [ ] manual backup and restore;
- [ ] data still present after closing and reopening the app;
- [ ] update from an earlier version without losing data.

### 6. Publish

1. Bring the changes to `main` with a pull request. After the merge, wait for the `CI` on `main` to end without errors: only there it tries all the builds.
2. Create and push a tag equal to the version in `pubspec.yaml`, for example `v1.0.1`:

   ```bash
   git switch main && git pull && git tag v1.0.1 && git push origin v1.0.1
   ```

3. In the `Actions` tab open the `Release` workflow. It runs the tests and creates the Linux, Windows and Android packages.
4. When the workflow waits for a review, check that the tag is the one just created, press `Review deployments`, select `release` and approve. The workflow signs the Android package and prepares a draft release with the file `SHA256SUMS.txt`, used to check all the packages. If the key is not the one of the previous versions, it stops.
5. Open the draft in the `Releases` page, download the packages and try them. Users cannot see the draft.
6. Write the release notes in English, then press `Publish release`.

As soon as the release is published, the installed apps offer it to their users, within a day. For this reason:

- publish only packages that have been tried: the app offers the release marked as `Latest`, never drafts or pre-releases;
- do not rename the packages: the app looks for `note-keeper-v<version>-android.apk`;
- the release notes are shown in the app as plain text: keep them short.

Version 1.0.1 and earlier do not look for updates: their users must install the next version by hand.

The Linux and Windows packages are for 64-bit computers (x64) and are not signed: Windows may show a SmartScreen warning. The Linux package is built on Ubuntu 24.04 and may not start on older systems.

Never attach the key, `key.properties`, databases or backups.

## Moving from the debug signature

An app installed with the debug signature cannot be updated with the signed one: it must be uninstalled.

> **Warning:** uninstalling deletes all data, including the backups in the default folder.

1. In the settings of the app choose a shared backup folder, for example in Documents, and save.
2. Create a manual backup.
3. Copy the whole `note-keeper-backups` folder, found inside the chosen folder, to a computer. Check that it contains a `backup_<date>_<time>` folder with the file `manifest.json`.
4. Check that the backup can be restored, for example on another device. It needs the password of the account stored in the backup.
5. Only after this check, uninstall the old app and install the signed one.
6. Register a temporary account, choose a backup folder, save, and copy `note-keeper-backups` into it.
7. Restore the backup. The original account replaces the temporary one.

Android may prevent the new installation from reading files created by the previous one. For this reason, keep the copy on the computer until the restore has succeeded.

## Platform notes

- **Windows:** do not change `CompanyName` and `ProductName` in `windows/runner/Runner.rc`. They decide the folder that holds the database key and the settings.
- **Linux and macOS:** do not change `APPLICATION_ID` and `PRODUCT_BUNDLE_IDENTIFIER`, for the same reason.
- **macOS:** access to a backup folder chosen by the user lasts until the app is closed. After a restart, choose it again or use the default folder. Distributing the app to other Macs without security warnings also requires Apple signing and notarization, not configured yet.
- **Android:** the system allows writing only to some shared folders. The app checks the folder before accepting it.

## Common problems

| Problem | Likely cause | Solution |
| --- | --- | --- |
| `Missing '...' in key.properties` | An entry is missing in the file | Add the entry shown |
| `Keystore file ... not found` | Wrong path in `storeFile` | Use the correct absolute path |
| `keystore password was incorrect` | Wrong password, or `\` not doubled | Correct `storePassword` and `keyPassword` |
| `The signing secrets are missing` in the `Release` workflow | Secrets missing, or not in the `release` environment | Follow [Configure signing on GitHub](#4-configure-signing-on-github) |
| `INSTALL_PARSE_FAILED_NO_CERTIFICATES` | Unsigned package | Create `android/key.properties` and build again |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | App installed with another signature | Follow [Moving from the debug signature](#moving-from-the-debug-signature) |
| `INSTALL_FAILED_VERSION_DOWNGRADE` | Number after the `+` too low | Increase it in `pubspec.yaml` and build again |
