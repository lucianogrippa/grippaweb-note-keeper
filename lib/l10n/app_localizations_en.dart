// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get languageName => 'English';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get close => 'Close';

  @override
  String get confirm => 'Confirm';

  @override
  String get name => 'Name';

  @override
  String get description => 'Description';

  @override
  String get content => 'Content';

  @override
  String get title => 'Title';

  @override
  String get settings => 'Settings';

  @override
  String get logout => 'Logout';

  @override
  String modifiedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Modified: $dateString';
  }

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String themeSaveFailed(Object error) {
    return 'Could not save theme: $error';
  }

  @override
  String get loginTitle => 'Login into account';

  @override
  String get login => 'Login';

  @override
  String get emailHint => 'Enter your email';

  @override
  String get passwordHint => 'Enter your password';

  @override
  String get emailRequired => 'Please enter your email';

  @override
  String get emailInvalid => 'Please enter a valid email address';

  @override
  String get passwordRequired => 'Please enter your password';

  @override
  String get invalidCredentials => 'Invalid username or password';

  @override
  String get registrationTitle => 'Registration Page';

  @override
  String get profileInformation => 'Profile Information';

  @override
  String get firstNameHint => 'Enter your first name';

  @override
  String get lastNameHint => 'Enter your last name';

  @override
  String get firstNameRequired => 'Please enter your first name';

  @override
  String get lastNameRequired => 'Please enter your last name';

  @override
  String get confirmPasswordHint => 'Confirm your password';

  @override
  String get masterPassword => 'Master Password';

  @override
  String get masterPasswordInfo =>
      'It encrypts the database on this device and must differ from your account password.';

  @override
  String get masterPasswordHint => 'Create your master password';

  @override
  String get confirmMasterPasswordHint => 'Confirm your master password';

  @override
  String get register => 'Register';

  @override
  String get clear => 'Clear';

  @override
  String forbiddenCharacters(String characters) {
    return 'The characters $characters are not allowed';
  }

  @override
  String get passwordCriteria =>
      'The password does not meet the criteria. 8 characters, 1 uppercase, 1 lowercase, 1 number, 1 special character.';

  @override
  String get confirmPasswordRequired => 'Please confirm your password';

  @override
  String get passwordsMismatch => 'Passwords do not match';

  @override
  String get masterPasswordRequired => 'Please enter your master password';

  @override
  String get masterPasswordMustDiffer =>
      'The master password must differ from your password';

  @override
  String get confirmMasterPasswordRequired =>
      'Please confirm your master password';

  @override
  String get masterPasswordsMismatch => 'Master passwords do not match';

  @override
  String get formHasErrors => 'Please correct the errors in the form';

  @override
  String get processingData => 'Processing Data';

  @override
  String get accountCreated => 'Account successfully created';

  @override
  String get accountCreationFailed => 'Failed to create account';

  @override
  String genericError(Object error) {
    return 'Error: $error';
  }

  @override
  String get sessionExpired => 'Session expired. Please sign in again.';

  @override
  String get emptyCategories => 'Use add button to add categories.';

  @override
  String get newCategory => 'New Category';

  @override
  String get addCategory => 'Add category';

  @override
  String get editCategoryTitle => 'Edit Category';

  @override
  String get editCategory => 'Edit category';

  @override
  String get deleteCategoryTitle => 'Delete Category';

  @override
  String get deleteCategory => 'Delete category';

  @override
  String get deleteCategoryMessage =>
      'Are you sure you want to delete this category? Categories containing groups cannot be deleted.';

  @override
  String get categoryHasGroups => 'Cannot delete a category containing groups.';

  @override
  String get categoryNotSaved =>
      'Could not save category: the name may already exist';

  @override
  String categorySaveFailed(Object error) {
    return 'Failed to save category: $error';
  }

  @override
  String get categoryNameRequired => 'Category name cannot be empty';

  @override
  String categoryNameTooLong(int max) {
    return 'Category name cannot exceed $max characters';
  }

  @override
  String get categoryDescriptionRequired =>
      'Category description cannot be empty';

  @override
  String categoryDescriptionTooLong(int max) {
    return 'Category description cannot exceed $max characters';
  }

  @override
  String get categoryNotFound => 'Category not found.';

  @override
  String get groups => 'Groups';

  @override
  String get emptyGroups => 'Use add button to add groups.';

  @override
  String get newGroup => 'New Group';

  @override
  String get addGroup => 'Add group';

  @override
  String get editGroupTitle => 'Edit Group';

  @override
  String get editGroup => 'Edit group';

  @override
  String get deleteGroupTitle => 'Delete Group';

  @override
  String get deleteGroup => 'Delete group';

  @override
  String get deleteGroupMessage =>
      'Are you sure you want to delete this group? Groups containing notes cannot be deleted.';

  @override
  String get groupHasNotes => 'Cannot delete a group containing notes.';

  @override
  String get groupNameRequired => 'Group name cannot be empty';

  @override
  String get groupNotSaved => 'Failed to save group.';

  @override
  String groupSaveFailed(Object error) {
    return 'Failed to save group: $error';
  }

  @override
  String get groupNotDeleted => 'Failed to delete group.';

  @override
  String groupDeleteFailed(Object error) {
    return 'Failed to delete group: $error';
  }

  @override
  String groupsLoadFailed(Object error) {
    return 'Failed to load groups: $error';
  }

  @override
  String get groupNotFound => 'Group not found.';

  @override
  String get groupClosed => 'The group is no longer open.';

  @override
  String get notes => 'Notes';

  @override
  String get emptyNotes => 'Use add button to add notes.';

  @override
  String get newNote => 'New Note';

  @override
  String get addNote => 'Add note';

  @override
  String get editNoteTitle => 'Edit Note';

  @override
  String get editNote => 'Edit note';

  @override
  String get deleteNoteTitle => 'Delete Note';

  @override
  String get deleteNote => 'Delete note';

  @override
  String get deleteNoteMessage => 'Are you sure you want to delete this note?';

  @override
  String get noteNotDeleted => 'Could not delete note.';

  @override
  String noteDeleteFailed(Object error) {
    return 'Could not delete note: $error';
  }

  @override
  String get noteNotFound => 'Note not found.';

  @override
  String get noteUnavailable => 'Note is no longer available.';

  @override
  String notesLoadFailed(Object error) {
    return 'Failed to load notes: $error';
  }

  @override
  String noteSavedReloadFailed(Object error) {
    return 'Note saved, but could not reload notes: $error';
  }

  @override
  String noteSaveFailed(Object error) {
    return 'Could not save note: $error';
  }

  @override
  String get noteRejected => 'Check the title and encryption settings.';

  @override
  String get noteNotDecrypted => 'Unable to decrypt note.';

  @override
  String noteDecryptFailed(Object error) {
    return 'Unable to decrypt note: $error';
  }

  @override
  String get showContent => 'Show content';

  @override
  String get hideContent => 'Hide content';

  @override
  String get copyNote => 'Copy note';

  @override
  String get copyTitle => 'Copy title';

  @override
  String get copyContent => 'Copy content';

  @override
  String get titleCopied => 'Title copied to clipboard.';

  @override
  String get contentCopied => 'Content copied to clipboard.';

  @override
  String copyFailed(Object error) {
    return 'Could not copy to clipboard: $error';
  }

  @override
  String get clipboardUnavailable => 'Clipboard is not available.';

  @override
  String get titleRequired => 'Title is required';

  @override
  String get encryptNote => 'Encrypt note';

  @override
  String get searchNotes => 'Search notes';

  @override
  String get searchFieldLabel => 'Search titles, descriptions and content';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get closeSearch => 'Close search';

  @override
  String get searchPrompt => 'Enter a title, description or content to search.';

  @override
  String searchFailed(Object error) {
    return 'Failed to search notes: $error';
  }

  @override
  String get searchNoResults => 'No notes match your search.';

  @override
  String get language => 'Language';

  @override
  String get languageLabel => 'Application language';

  @override
  String get languageDevice => 'Device language';

  @override
  String get languageSaveFailed => 'Could not save the language';

  @override
  String get session => 'Session';

  @override
  String get sessionDuration => 'Maximum session duration';

  @override
  String get sessionDurationHelp => 'Applies from the next login';

  @override
  String get loginAtEveryStart => 'Login at every start';

  @override
  String hours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get settingsSaved => 'Settings saved';

  @override
  String get settingsSaveFailed => 'Could not save the settings';

  @override
  String get backup => 'Backup';

  @override
  String get backupRetention => 'Days to keep backups in the history';

  @override
  String get neverDeleted => 'Never deleted';

  @override
  String get automaticBackup => 'Automatic backup';

  @override
  String get automaticBackupHelp => 'When on, a backup is created every day';

  @override
  String get backupLocation => 'Backup location on disk';

  @override
  String get backupLocationUnavailable =>
      'The backup folder is not accessible. Choose another one.';

  @override
  String get defaultFolder => 'Default folder';

  @override
  String get change => 'Change';

  @override
  String get select => 'Select';

  @override
  String get useDefaultLocation => 'Use default location';

  @override
  String get createBackup => 'Create backup';

  @override
  String get createBackupMessage =>
      'Enter your current password to create the backup.';

  @override
  String get backupCreated => 'Backup created';

  @override
  String get backupCreationFailed => 'Could not create the backup';

  @override
  String get backupInProgress => 'Another backup operation is in progress';

  @override
  String get currentPassword => 'Current password';

  @override
  String get backupPassword => 'Backup password';

  @override
  String get invalidPassword => 'Invalid password';

  @override
  String get restore => 'Restore';

  @override
  String get restoreBackup => 'Restore backup';

  @override
  String restoreBackupMessage(String date) {
    return 'Restore the backup of $date.\nEnter the password of the profile stored in the backup.';
  }

  @override
  String get backupRestored => 'Backup restored';

  @override
  String get backupRestoreFailed => 'Could not restore the backup';

  @override
  String get deleteBackup => 'Delete backup';

  @override
  String deleteBackupMessage(String name) {
    return 'Permanently delete $name?';
  }

  @override
  String get backupDeleteFailed => 'Could not delete the backup';

  @override
  String get history => 'History';

  @override
  String get backupHistory => 'Backup history';

  @override
  String get noBackups => 'No backups available';

  @override
  String backupDate(DateTime date, DateTime time) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);
    final intl.DateFormat timeDateFormat = intl.DateFormat.Hm(localeName);
    final String timeString = timeDateFormat.format(time);

    return '$dateString $timeString';
  }

  @override
  String backupDateLabel(String date) {
    return 'Date: $date';
  }

  @override
  String backupArchive(String name) {
    return 'Archive: $name';
  }

  @override
  String get backupAutomatic => 'Automatic';

  @override
  String get backupManual => 'Manual';

  @override
  String get transfer => 'Transfer between devices';

  @override
  String get transferHelp =>
      'Send categories, groups and notes to another device with an encrypted file or via Wi-Fi.';

  @override
  String get transferOpen => 'Export or import';

  @override
  String get transferLoadFailed => 'Could not load the items to export';

  @override
  String get accountCopy => 'Copy the account to another device';

  @override
  String get accountCopyHelp =>
      'Use the same account, with its passwords and all its notes, on a device where there is none. After the copy the two devices are independent: later changes do not pass from one to the other.';

  @override
  String get accountCopyPasswordMessage =>
      'Enter your current password to copy the account.';

  @override
  String get accountCopySendHelp =>
      'On the other device, connected to the same network, open Note Keeper and choose \"I already have an account\" in the registration page, then \"Receive via Wi-Fi\". Enter these values and the password of this account. Keep this window open.';

  @override
  String get accountCopyFailed => 'Could not copy the account';

  @override
  String get accountCopyTooLarge =>
      'The account is too big to be copied. Use a backup instead.';

  @override
  String get accountReceive => 'I already have an account';

  @override
  String get accountReceiveHelp =>
      'On the device with the account open Settings and choose \"Copy the account to another device\". Then receive it here. You need the code shown there and the password of the account.';

  @override
  String get accountReceivePasswordMessage =>
      'Enter the password of the account you are copying.';

  @override
  String get accountReceiveCreateNew => 'Create a new account';

  @override
  String get accountReceived =>
      'Account copied. Log in with the same email and password.';

  @override
  String get accountReceiveFailed => 'The account was not copied. Try again.';

  @override
  String get accountReceiveExists =>
      'This device already has an account, which was not changed.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountHelp =>
      'Deletes the profile, all the notes and the database key from this device. Other devices with a copy of the account are not changed.';

  @override
  String get deleteAccountWarning =>
      'This cannot be undone. If you could need your notes again, create a backup first.';

  @override
  String get deleteAccountCopies =>
      'Also delete the backups and the old databases set aside';

  @override
  String get deleteAccountCopiesHelp =>
      'Backups are deleted only from the folder chosen in the settings. Without this option they stay, and can be restored with the password of this account.';

  @override
  String get deleteAccountCodeHelp => 'To confirm, type this code:';

  @override
  String get deleteAccountCode => 'Confirmation code';

  @override
  String get deleteAccountDone => 'Account deleted';

  @override
  String get deleteAccountFailed => 'The account was not deleted. Try again.';

  @override
  String get deleteAccountCopiesFailed =>
      'The backup folder is not accessible, so the account was not deleted. Check the folder, or turn off the deletion of the backups.';

  @override
  String get exportItems => 'Export';

  @override
  String get exportHelp =>
      'Choose what to send, then save it to an encrypted file or send it via Wi-Fi.';

  @override
  String get exportPasswordMessage =>
      'Enter your current password to export the selected items.';

  @override
  String exportSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items selected',
      one: '1 item selected',
      zero: 'Nothing selected',
    );
    return '$_temp0';
  }

  @override
  String get selectAll => 'Select all';

  @override
  String get exportCompleted => 'Export completed';

  @override
  String exportFile(String path) {
    return 'File: $path';
  }

  @override
  String get exportCodeHelp =>
      'To open the file you need this code. Write it down now: it is not shown again. Do not send it together with the file.';

  @override
  String get exportDeleteHelp => 'Delete the file after importing it.';

  @override
  String get copyCode => 'Copy code';

  @override
  String get codeCopied => 'Code copied to clipboard.';

  @override
  String get exportFailed => 'Could not export the items';

  @override
  String get exportLocationUnavailable =>
      'The folder is not accessible. Choose another one.';

  @override
  String exportNoteUnreadable(String title) {
    return 'Nothing was exported: the note \"$title\" cannot be decrypted';
  }

  @override
  String get importItems => 'Import';

  @override
  String get importHelp =>
      'Choose a file created on another device, or receive the data via Wi-Fi. You can check the changes before saving them.';

  @override
  String get importChooseFile => 'Choose file';

  @override
  String get importCodeMessage =>
      'Enter the code shown when the file was created.';

  @override
  String get importCode => 'Code';

  @override
  String get importContinue => 'Continue';

  @override
  String get importPreview => 'Import preview';

  @override
  String importExportedOn(String date) {
    return 'File created on $date';
  }

  @override
  String importNewItems(int categories, int groups, int notes) {
    String _temp0 = intl.Intl.pluralLogic(
      categories,
      locale: localeName,
      other: '$categories categories',
      one: '1 category',
    );
    String _temp1 = intl.Intl.pluralLogic(
      groups,
      locale: localeName,
      other: '$groups groups',
      one: '1 group',
    );
    String _temp2 = intl.Intl.pluralLogic(
      notes,
      locale: localeName,
      other: '$notes notes',
      one: '1 note',
    );
    return 'New: $_temp0, $_temp1, $_temp2';
  }

  @override
  String importUnchanged(int count) {
    return 'Already up to date: $count';
  }

  @override
  String importReplaced(int count) {
    return 'Replaced on this device by a more recent version ($count)';
  }

  @override
  String importKept(int count) {
    return 'Not imported: this device has a more recent version ($count)';
  }

  @override
  String importMerged(int count) {
    return 'Merged with the one with the same name ($count)';
  }

  @override
  String importRenamed(int count) {
    return 'Renamed, because the title is already used ($count)';
  }

  @override
  String get importNoChanges =>
      'There is nothing to import: this device is up to date.';

  @override
  String get importCompleted => 'Import completed';

  @override
  String get importFailed => 'Could not import the file';

  @override
  String get importIncomplete =>
      'The import stopped before the end. Import the file again to complete it.';

  @override
  String get importFileInvalid => 'The file is not a valid export';

  @override
  String get importFileUnsupported =>
      'The file was created by a more recent version. Update the application.';

  @override
  String get importCodeInvalid => 'The code is wrong or the data is damaged';

  @override
  String get exportToFile => 'Save to file';

  @override
  String get networkSend => 'Send via Wi-Fi';

  @override
  String get networkReceive => 'Receive via Wi-Fi';

  @override
  String get networkSendHelp =>
      'On the other device, connected to the same network, open this page and choose \"Receive via Wi-Fi\". Then enter these values. Keep this window open.';

  @override
  String get networkReceiveHelp =>
      'Enter the address and the code shown on the other device.';

  @override
  String get networkAddress => 'Address';

  @override
  String get networkManyAddresses =>
      'If the first address does not work, try the next one.';

  @override
  String get networkFieldRequired => 'This field is required';

  @override
  String get networkWaiting => 'Waiting for the other device...';

  @override
  String get networkDelivered =>
      'Data sent. Complete the import on the other device, then close this window.';

  @override
  String get networkExpired =>
      'Time is up: close this window and send the data again.';

  @override
  String get networkUnavailable =>
      'No local network found. Connect the device to the Wi-Fi and try again.';

  @override
  String get networkAddressInvalid =>
      'The address is not valid. Copy it exactly as shown on the other device.';

  @override
  String get networkUnreachable =>
      'The other device does not answer. Check that both are on the same network, that the window on the other device is open and that no firewall blocks the connection.';

  @override
  String get updates => 'Updates';

  @override
  String get updateAutomaticCheck => 'Check for updates automatically';

  @override
  String get updateAutomaticCheckHelp =>
      'Once a day the app asks GitHub for the latest version. No personal data is sent.';

  @override
  String updateInstalledVersion(String version) {
    return 'Installed version: $version';
  }

  @override
  String get updateCheckNow => 'Check now';

  @override
  String get updateNotFound => 'The app is up to date';

  @override
  String get updateAvailable => 'New version available';

  @override
  String updateVersions(String version, String installed) {
    return 'Version $version is available. You have version $installed.';
  }

  @override
  String get updateInstallHelp =>
      'The app downloads the update and backs up your data, then Android asks you to confirm. At the end, open the app again.';

  @override
  String get updatePageHelp =>
      'The download page opens in the browser. Create a backup before installing the new version.';

  @override
  String get updateNotes => 'What\'s new';

  @override
  String get updateLater => 'Later';

  @override
  String get updateInstall => 'Update';

  @override
  String get updateOpenPage => 'Open the download page';

  @override
  String updateDownloading(int percent) {
    return 'Downloading: $percent%';
  }

  @override
  String get updateBackingUp => 'Backing up your data...';

  @override
  String get updateInstalling =>
      'Confirm the installation in the Android window, then wait: the app closes by itself.';

  @override
  String get updateUnreachable =>
      'GitHub does not answer. Check the internet connection and try again.';

  @override
  String get updateDamaged =>
      'The downloaded file is not the published one and was deleted. Try again.';

  @override
  String get updateBackupFailed =>
      'The backup failed, so nothing was installed. Check the backup folder in the settings.';

  @override
  String get updateCancelled => 'Installation cancelled or blocked by Android';

  @override
  String updateFailed(String page) {
    return 'The update was not installed. Try again, or download it from this page: $page';
  }

  @override
  String updatePageFailed(String page) {
    return 'The browser did not open. Go to this page: $page';
  }

  @override
  String get updateSettingFailed => 'Could not save the choice';

  @override
  String get recoveryTitle => 'Your notes are locked';

  @override
  String get recoveryHelp =>
      'The app cannot read the key of the database. This happens if the system keyring is locked, or if the screen lock of the phone was removed. Your notes were not deleted.';

  @override
  String get recoveryRetry => 'Try again';

  @override
  String get recoveryRetryFailed => 'The key is still not available';

  @override
  String get recoveryMasterPasswordHelp =>
      'If trying again does not work, enter the master password chosen during registration.';

  @override
  String get recoveryUnlock => 'Unlock';

  @override
  String get recoveryWrongPassword =>
      'The master password does not open the database';

  @override
  String get recoveryFailed => 'Could not complete the operation. Try again.';

  @override
  String get recoveryStartOver => 'Start over';

  @override
  String get recoveryStartOverMessage =>
      'You will register again with an empty database. Then you can restore a backup from the settings. The current database is not deleted: it is moved to another folder.';

  @override
  String get recoveryScreenLockTitle => 'Screen lock required';

  @override
  String get recoveryScreenLockHelp =>
      'Android protects the key of your notes with the screen lock of the phone. Set a PIN, a pattern or a password in the Android settings, then come back here and try again. Notes already saved were not deleted.';

  @override
  String get autoLock => 'Automatic lock';

  @override
  String get autoLockHelp =>
      'Asks for the password after this time without using the app';

  @override
  String get autoLockNever => 'Never';

  @override
  String minutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get lockTitle => 'App locked';

  @override
  String get lockHelp =>
      'The app was not used for a while. Enter the account password to continue from where you were.';
}
