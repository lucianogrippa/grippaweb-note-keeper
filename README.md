# Note Keeper

Note Keeper is an offline app for organizing notes and securely storing sensitive information, such as passwords. Your data stays on your device and is not sent to a server or cloud service. The app goes online only to look for a new version, and this can be turned off. The local database is encrypted, with a key derived from the master password you choose during registration. The key is stored using the platform's secure storage.

Organize your notes into categories and groups, and protect access to the app with a local account.

Read the use        r and developer guides, in [English](https://lucianogrippa.github.io/grippaweb-note-keeper/en/) or [Italian](https://lucianogrippa.github.io/grippaweb-note-keeper/), or the [functional specification](docs/README.md).

## Getting started

### Supported platforms

Note Keeper is currently configured for Android, Linux, macOS, and Windows. There are no ready-made packages for macOS: build it from the source code on a Mac. iOS and the web are not supported.

### Run from source

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install), then run:

```bash
flutter pub get
flutter run -d <device-id>
```

The app started this way uses the same data as the installed one. On Linux, `./tool/run_isolated.sh` runs the debug build with separate test data.

To create a release build, use the command for your target platform:

```bash
flutter build apk
flutter build linux
flutter build macos
flutter build windows
```

The Android package is signed only if `android/key.properties` exists: see the [release guide](docs/RELEASE.md). Without it, use a debug build to try the app on a device.

If a prebuilt release is available, download it from the project's [Releases](https://github.com/lucianogrippa/grippaweb-note-keeper/releases) page.

## License

Note Keeper is available under the [PolyForm Noncommercial License 1.0.0](LICENSE.md). You can use, change and share it for any noncommercial purpose, keeping the license and its notice.

Commercial use needs permission from the author. To ask for it, write to [info@grippaweb.eu](mailto:info@grippaweb.eu) or [open an issue](https://github.com/lucianogrippa/grippaweb-note-keeper/issues/new), and describe the intended use. Issues are public: use the email for confidential information.

Third-party components keep their own licenses. The Roboto font is under the [Apache License 2.0](assets/fonts/Roboto_LICENSE.txt).
