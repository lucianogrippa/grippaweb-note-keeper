import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('it'),
  ];

  /// No description provided for @languageName.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageName;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @content.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get content;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @modifiedOn.
  ///
  /// In en, this message translates to:
  /// **'Modified: {date}'**
  String modifiedOn(DateTime date);

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save theme: {error}'**
  String themeSaveFailed(Object error);

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Login into account'**
  String get loginTitle;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get emailHint;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordHint;

  /// No description provided for @emailRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email'**
  String get emailRequired;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get emailInvalid;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get passwordRequired;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or password'**
  String get invalidCredentials;

  /// No description provided for @registrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Registration Page'**
  String get registrationTitle;

  /// No description provided for @profileInformation.
  ///
  /// In en, this message translates to:
  /// **'Profile Information'**
  String get profileInformation;

  /// No description provided for @firstNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your first name'**
  String get firstNameHint;

  /// No description provided for @lastNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your last name'**
  String get lastNameHint;

  /// No description provided for @firstNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your first name'**
  String get firstNameRequired;

  /// No description provided for @lastNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your last name'**
  String get lastNameRequired;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm your password'**
  String get confirmPasswordHint;

  /// No description provided for @masterPassword.
  ///
  /// In en, this message translates to:
  /// **'Master Password'**
  String get masterPassword;

  /// No description provided for @masterPasswordInfo.
  ///
  /// In en, this message translates to:
  /// **'It encrypts the database on this device and must differ from your account password.'**
  String get masterPasswordInfo;

  /// No description provided for @masterPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Create your master password'**
  String get masterPasswordHint;

  /// No description provided for @confirmMasterPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Confirm your master password'**
  String get confirmMasterPasswordHint;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @forbiddenCharacters.
  ///
  /// In en, this message translates to:
  /// **'The characters {characters} are not allowed'**
  String forbiddenCharacters(String characters);

  /// No description provided for @passwordCriteria.
  ///
  /// In en, this message translates to:
  /// **'The password does not meet the criteria. 8 characters, 1 uppercase, 1 lowercase, 1 number, 1 special character.'**
  String get passwordCriteria;

  /// No description provided for @confirmPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your password'**
  String get confirmPasswordRequired;

  /// No description provided for @passwordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match'**
  String get passwordsMismatch;

  /// No description provided for @masterPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your master password'**
  String get masterPasswordRequired;

  /// No description provided for @masterPasswordMustDiffer.
  ///
  /// In en, this message translates to:
  /// **'The master password must differ from your password'**
  String get masterPasswordMustDiffer;

  /// No description provided for @confirmMasterPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please confirm your master password'**
  String get confirmMasterPasswordRequired;

  /// No description provided for @masterPasswordsMismatch.
  ///
  /// In en, this message translates to:
  /// **'Master passwords do not match'**
  String get masterPasswordsMismatch;

  /// No description provided for @formHasErrors.
  ///
  /// In en, this message translates to:
  /// **'Please correct the errors in the form'**
  String get formHasErrors;

  /// No description provided for @processingData.
  ///
  /// In en, this message translates to:
  /// **'Processing Data'**
  String get processingData;

  /// No description provided for @accountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account successfully created'**
  String get accountCreated;

  /// No description provided for @accountCreationFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create account'**
  String get accountCreationFailed;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String genericError(Object error);

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @emptyCategories.
  ///
  /// In en, this message translates to:
  /// **'Use add button to add categories.'**
  String get emptyCategories;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New Category'**
  String get newCategory;

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'Add category'**
  String get addCategory;

  /// No description provided for @editCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Category'**
  String get editCategoryTitle;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @deleteCategoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Category'**
  String get deleteCategoryTitle;

  /// No description provided for @deleteCategory.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get deleteCategory;

  /// No description provided for @deleteCategoryMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this category? Categories containing groups cannot be deleted.'**
  String get deleteCategoryMessage;

  /// No description provided for @categoryHasGroups.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete a category containing groups.'**
  String get categoryHasGroups;

  /// No description provided for @categoryNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Could not save category: the name may already exist'**
  String get categoryNotSaved;

  /// No description provided for @categorySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save category: {error}'**
  String categorySaveFailed(Object error);

  /// No description provided for @categoryNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Category name cannot be empty'**
  String get categoryNameRequired;

  /// No description provided for @categoryNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Category name cannot exceed {max} characters'**
  String categoryNameTooLong(int max);

  /// No description provided for @categoryDescriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'Category description cannot be empty'**
  String get categoryDescriptionRequired;

  /// No description provided for @categoryDescriptionTooLong.
  ///
  /// In en, this message translates to:
  /// **'Category description cannot exceed {max} characters'**
  String categoryDescriptionTooLong(int max);

  /// No description provided for @categoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Category not found.'**
  String get categoryNotFound;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// No description provided for @emptyGroups.
  ///
  /// In en, this message translates to:
  /// **'Use add button to add groups.'**
  String get emptyGroups;

  /// No description provided for @newGroup.
  ///
  /// In en, this message translates to:
  /// **'New Group'**
  String get newGroup;

  /// No description provided for @addGroup.
  ///
  /// In en, this message translates to:
  /// **'Add group'**
  String get addGroup;

  /// No description provided for @editGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Group'**
  String get editGroupTitle;

  /// No description provided for @editGroup.
  ///
  /// In en, this message translates to:
  /// **'Edit group'**
  String get editGroup;

  /// No description provided for @deleteGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Group'**
  String get deleteGroupTitle;

  /// No description provided for @deleteGroup.
  ///
  /// In en, this message translates to:
  /// **'Delete group'**
  String get deleteGroup;

  /// No description provided for @deleteGroupMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this group? Groups containing notes cannot be deleted.'**
  String get deleteGroupMessage;

  /// No description provided for @groupHasNotes.
  ///
  /// In en, this message translates to:
  /// **'Cannot delete a group containing notes.'**
  String get groupHasNotes;

  /// No description provided for @groupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Group name cannot be empty'**
  String get groupNameRequired;

  /// No description provided for @groupNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Failed to save group.'**
  String get groupNotSaved;

  /// No description provided for @groupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save group: {error}'**
  String groupSaveFailed(Object error);

  /// No description provided for @groupNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete group.'**
  String get groupNotDeleted;

  /// No description provided for @groupDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete group: {error}'**
  String groupDeleteFailed(Object error);

  /// No description provided for @groupsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load groups: {error}'**
  String groupsLoadFailed(Object error);

  /// No description provided for @groupNotFound.
  ///
  /// In en, this message translates to:
  /// **'Group not found.'**
  String get groupNotFound;

  /// No description provided for @groupClosed.
  ///
  /// In en, this message translates to:
  /// **'The group is no longer open.'**
  String get groupClosed;

  /// No description provided for @notes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get notes;

  /// No description provided for @emptyNotes.
  ///
  /// In en, this message translates to:
  /// **'Use add button to add notes.'**
  String get emptyNotes;

  /// No description provided for @newNote.
  ///
  /// In en, this message translates to:
  /// **'New Note'**
  String get newNote;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @editNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Note'**
  String get editNoteTitle;

  /// No description provided for @editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// No description provided for @deleteNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Note'**
  String get deleteNoteTitle;

  /// No description provided for @deleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNote;

  /// No description provided for @deleteNoteMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this note?'**
  String get deleteNoteMessage;

  /// No description provided for @noteNotDeleted.
  ///
  /// In en, this message translates to:
  /// **'Could not delete note.'**
  String get noteNotDeleted;

  /// No description provided for @noteDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete note: {error}'**
  String noteDeleteFailed(Object error);

  /// No description provided for @noteNotFound.
  ///
  /// In en, this message translates to:
  /// **'Note not found.'**
  String get noteNotFound;

  /// No description provided for @noteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Note is no longer available.'**
  String get noteUnavailable;

  /// No description provided for @notesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load notes: {error}'**
  String notesLoadFailed(Object error);

  /// No description provided for @noteSavedReloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Note saved, but could not reload notes: {error}'**
  String noteSavedReloadFailed(Object error);

  /// No description provided for @noteSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save note: {error}'**
  String noteSaveFailed(Object error);

  /// No description provided for @noteRejected.
  ///
  /// In en, this message translates to:
  /// **'Check the title and encryption settings.'**
  String get noteRejected;

  /// No description provided for @noteNotDecrypted.
  ///
  /// In en, this message translates to:
  /// **'Unable to decrypt note.'**
  String get noteNotDecrypted;

  /// No description provided for @noteDecryptFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to decrypt note: {error}'**
  String noteDecryptFailed(Object error);

  /// No description provided for @showContent.
  ///
  /// In en, this message translates to:
  /// **'Show content'**
  String get showContent;

  /// No description provided for @hideContent.
  ///
  /// In en, this message translates to:
  /// **'Hide content'**
  String get hideContent;

  /// No description provided for @copyNote.
  ///
  /// In en, this message translates to:
  /// **'Copy note'**
  String get copyNote;

  /// No description provided for @copyTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy title'**
  String get copyTitle;

  /// No description provided for @copyContent.
  ///
  /// In en, this message translates to:
  /// **'Copy content'**
  String get copyContent;

  /// No description provided for @titleCopied.
  ///
  /// In en, this message translates to:
  /// **'Title copied to clipboard.'**
  String get titleCopied;

  /// No description provided for @contentCopied.
  ///
  /// In en, this message translates to:
  /// **'Content copied to clipboard.'**
  String get contentCopied;

  /// No description provided for @copyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy to clipboard: {error}'**
  String copyFailed(Object error);

  /// No description provided for @clipboardUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Clipboard is not available.'**
  String get clipboardUnavailable;

  /// No description provided for @titleRequired.
  ///
  /// In en, this message translates to:
  /// **'Title is required'**
  String get titleRequired;

  /// No description provided for @encryptNote.
  ///
  /// In en, this message translates to:
  /// **'Encrypt note'**
  String get encryptNote;

  /// No description provided for @searchNotes.
  ///
  /// In en, this message translates to:
  /// **'Search notes'**
  String get searchNotes;

  /// No description provided for @searchFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Search titles, descriptions and content'**
  String get searchFieldLabel;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @closeSearch.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get closeSearch;

  /// No description provided for @searchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter a title, description or content to search.'**
  String get searchPrompt;

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to search notes: {error}'**
  String searchFailed(Object error);

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No notes match your search.'**
  String get searchNoResults;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Application language'**
  String get languageLabel;

  /// No description provided for @languageDevice.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get languageDevice;

  /// No description provided for @languageSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the language'**
  String get languageSaveFailed;

  /// No description provided for @session.
  ///
  /// In en, this message translates to:
  /// **'Session'**
  String get session;

  /// No description provided for @sessionDuration.
  ///
  /// In en, this message translates to:
  /// **'Maximum session duration'**
  String get sessionDuration;

  /// No description provided for @sessionDurationHelp.
  ///
  /// In en, this message translates to:
  /// **'Applies from the next login'**
  String get sessionDurationHelp;

  /// No description provided for @loginAtEveryStart.
  ///
  /// In en, this message translates to:
  /// **'Login at every start'**
  String get loginAtEveryStart;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String hours(int count);

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String days(int count);

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved'**
  String get settingsSaved;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the settings'**
  String get settingsSaveFailed;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backup;

  /// No description provided for @backupRetention.
  ///
  /// In en, this message translates to:
  /// **'Days to keep backups in the history'**
  String get backupRetention;

  /// No description provided for @neverDeleted.
  ///
  /// In en, this message translates to:
  /// **'Never deleted'**
  String get neverDeleted;

  /// No description provided for @automaticBackup.
  ///
  /// In en, this message translates to:
  /// **'Automatic backup'**
  String get automaticBackup;

  /// No description provided for @automaticBackupHelp.
  ///
  /// In en, this message translates to:
  /// **'When on, a backup is created every day'**
  String get automaticBackupHelp;

  /// No description provided for @backupLocation.
  ///
  /// In en, this message translates to:
  /// **'Backup location on disk'**
  String get backupLocation;

  /// No description provided for @backupLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The backup folder is not accessible. Choose another one.'**
  String get backupLocationUnavailable;

  /// No description provided for @defaultFolder.
  ///
  /// In en, this message translates to:
  /// **'Default folder'**
  String get defaultFolder;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @useDefaultLocation.
  ///
  /// In en, this message translates to:
  /// **'Use default location'**
  String get useDefaultLocation;

  /// No description provided for @createBackup.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get createBackup;

  /// No description provided for @createBackupMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password to create the backup.'**
  String get createBackupMessage;

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get backupCreated;

  /// No description provided for @backupCreationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not create the backup'**
  String get backupCreationFailed;

  /// No description provided for @backupInProgress.
  ///
  /// In en, this message translates to:
  /// **'Another backup operation is in progress'**
  String get backupInProgress;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @backupPassword.
  ///
  /// In en, this message translates to:
  /// **'Backup password'**
  String get backupPassword;

  /// No description provided for @invalidPassword.
  ///
  /// In en, this message translates to:
  /// **'Invalid password'**
  String get invalidPassword;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreBackup.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restoreBackup;

  /// No description provided for @restoreBackupMessage.
  ///
  /// In en, this message translates to:
  /// **'Restore the backup of {date}.\nEnter the password of the profile stored in the backup.'**
  String restoreBackupMessage(String date);

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get backupRestored;

  /// No description provided for @backupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not restore the backup'**
  String get backupRestoreFailed;

  /// No description provided for @deleteBackup.
  ///
  /// In en, this message translates to:
  /// **'Delete backup'**
  String get deleteBackup;

  /// No description provided for @deleteBackupMessage.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {name}?'**
  String deleteBackupMessage(String name);

  /// No description provided for @backupDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the backup'**
  String get backupDeleteFailed;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @backupHistory.
  ///
  /// In en, this message translates to:
  /// **'Backup history'**
  String get backupHistory;

  /// No description provided for @noBackups.
  ///
  /// In en, this message translates to:
  /// **'No backups available'**
  String get noBackups;

  /// No description provided for @backupDate.
  ///
  /// In en, this message translates to:
  /// **'{date} {time}'**
  String backupDate(DateTime date, DateTime time);

  /// No description provided for @backupDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date: {date}'**
  String backupDateLabel(String date);

  /// No description provided for @backupArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive: {name}'**
  String backupArchive(String name);

  /// No description provided for @backupAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get backupAutomatic;

  /// No description provided for @backupManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get backupManual;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer between devices'**
  String get transfer;

  /// No description provided for @transferHelp.
  ///
  /// In en, this message translates to:
  /// **'Send categories, groups and notes to another device with an encrypted file or via Wi-Fi.'**
  String get transferHelp;

  /// No description provided for @transferOpen.
  ///
  /// In en, this message translates to:
  /// **'Export or import'**
  String get transferOpen;

  /// No description provided for @transferLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the items to export'**
  String get transferLoadFailed;

  /// No description provided for @accountCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the account to another device'**
  String get accountCopy;

  /// No description provided for @accountCopyHelp.
  ///
  /// In en, this message translates to:
  /// **'Use the same account, with its passwords and all its notes, on a device where there is none. After the copy the two devices are independent: later changes do not pass from one to the other.'**
  String get accountCopyHelp;

  /// No description provided for @accountCopyPasswordMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password to copy the account.'**
  String get accountCopyPasswordMessage;

  /// No description provided for @accountCopySendHelp.
  ///
  /// In en, this message translates to:
  /// **'On the other device, connected to the same network, open Note Keeper and choose \"I already have an account\" in the registration page, then \"Receive via Wi-Fi\". Enter these values and the password of this account. Keep this window open.'**
  String get accountCopySendHelp;

  /// No description provided for @accountCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy the account'**
  String get accountCopyFailed;

  /// No description provided for @accountCopyTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The account is too big to be copied. Use a backup instead.'**
  String get accountCopyTooLarge;

  /// No description provided for @accountReceive.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get accountReceive;

  /// No description provided for @accountReceiveHelp.
  ///
  /// In en, this message translates to:
  /// **'On the device with the account open Settings and choose \"Copy the account to another device\". Then receive it here. You need the code shown there and the password of the account.'**
  String get accountReceiveHelp;

  /// No description provided for @accountReceivePasswordMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter the password of the account you are copying.'**
  String get accountReceivePasswordMessage;

  /// No description provided for @accountReceiveCreateNew.
  ///
  /// In en, this message translates to:
  /// **'Create a new account'**
  String get accountReceiveCreateNew;

  /// No description provided for @accountReceived.
  ///
  /// In en, this message translates to:
  /// **'Account copied. Log in with the same email and password.'**
  String get accountReceived;

  /// No description provided for @accountReceiveFailed.
  ///
  /// In en, this message translates to:
  /// **'The account was not copied. Try again.'**
  String get accountReceiveFailed;

  /// No description provided for @accountReceiveExists.
  ///
  /// In en, this message translates to:
  /// **'This device already has an account, which was not changed.'**
  String get accountReceiveExists;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountHelp.
  ///
  /// In en, this message translates to:
  /// **'Deletes the profile, all the notes and the database key from this device. Other devices with a copy of the account are not changed.'**
  String get deleteAccountHelp;

  /// No description provided for @deleteAccountWarning.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone. If you could need your notes again, create a backup first.'**
  String get deleteAccountWarning;

  /// No description provided for @deleteAccountCopies.
  ///
  /// In en, this message translates to:
  /// **'Also delete the backups and the old databases set aside'**
  String get deleteAccountCopies;

  /// No description provided for @deleteAccountCopiesHelp.
  ///
  /// In en, this message translates to:
  /// **'Backups are deleted only from the folder chosen in the settings. Without this option they stay, and can be restored with the password of this account.'**
  String get deleteAccountCopiesHelp;

  /// No description provided for @deleteAccountCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'To confirm, type this code:'**
  String get deleteAccountCodeHelp;

  /// No description provided for @deleteAccountCode.
  ///
  /// In en, this message translates to:
  /// **'Confirmation code'**
  String get deleteAccountCode;

  /// No description provided for @deleteAccountDone.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'The account was not deleted. Try again.'**
  String get deleteAccountFailed;

  /// No description provided for @deleteAccountCopiesFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup folder is not accessible, so the account was not deleted. Check the folder, or turn off the deletion of the backups.'**
  String get deleteAccountCopiesFailed;

  /// No description provided for @exportItems.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportItems;

  /// No description provided for @exportHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose what to send, then save it to an encrypted file or send it via Wi-Fi.'**
  String get exportHelp;

  /// No description provided for @exportPasswordMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password to export the selected items.'**
  String get exportPasswordMessage;

  /// No description provided for @exportSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing selected} =1{1 item selected} other{{count} items selected}}'**
  String exportSelected(int count);

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @exportCompleted.
  ///
  /// In en, this message translates to:
  /// **'Export completed'**
  String get exportCompleted;

  /// No description provided for @exportFile.
  ///
  /// In en, this message translates to:
  /// **'File: {path}'**
  String exportFile(String path);

  /// No description provided for @exportCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'To open the file you need this code. Write it down now: it is not shown again. Do not send it together with the file.'**
  String get exportCodeHelp;

  /// No description provided for @exportDeleteHelp.
  ///
  /// In en, this message translates to:
  /// **'Delete the file after importing it.'**
  String get exportDeleteHelp;

  /// No description provided for @copyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get copyCode;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied to clipboard.'**
  String get codeCopied;

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not export the items'**
  String get exportFailed;

  /// No description provided for @exportLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The folder is not accessible. Choose another one.'**
  String get exportLocationUnavailable;

  /// No description provided for @exportNoteUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Nothing was exported: the note \"{title}\" cannot be decrypted'**
  String exportNoteUnreadable(String title);

  /// No description provided for @importItems.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importItems;

  /// No description provided for @importHelp.
  ///
  /// In en, this message translates to:
  /// **'Choose a file created on another device, or receive the data via Wi-Fi. You can check the changes before saving them.'**
  String get importHelp;

  /// No description provided for @importChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get importChooseFile;

  /// No description provided for @importCodeMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter the code shown when the file was created.'**
  String get importCodeMessage;

  /// No description provided for @importCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get importCode;

  /// No description provided for @importContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get importContinue;

  /// No description provided for @importPreview.
  ///
  /// In en, this message translates to:
  /// **'Import preview'**
  String get importPreview;

  /// No description provided for @importExportedOn.
  ///
  /// In en, this message translates to:
  /// **'File created on {date}'**
  String importExportedOn(String date);

  /// No description provided for @importNewItems.
  ///
  /// In en, this message translates to:
  /// **'New: {categories, plural, =1{1 category} other{{categories} categories}}, {groups, plural, =1{1 group} other{{groups} groups}}, {notes, plural, =1{1 note} other{{notes} notes}}'**
  String importNewItems(int categories, int groups, int notes);

  /// No description provided for @importUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Already up to date: {count}'**
  String importUnchanged(int count);

  /// No description provided for @importReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced on this device by a more recent version ({count})'**
  String importReplaced(int count);

  /// No description provided for @importKept.
  ///
  /// In en, this message translates to:
  /// **'Not imported: this device has a more recent version ({count})'**
  String importKept(int count);

  /// No description provided for @importMerged.
  ///
  /// In en, this message translates to:
  /// **'Merged with the one with the same name ({count})'**
  String importMerged(int count);

  /// No description provided for @importRenamed.
  ///
  /// In en, this message translates to:
  /// **'Renamed, because the title is already used ({count})'**
  String importRenamed(int count);

  /// No description provided for @importNoChanges.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to import: this device is up to date.'**
  String get importNoChanges;

  /// No description provided for @importCompleted.
  ///
  /// In en, this message translates to:
  /// **'Import completed'**
  String get importCompleted;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not import the file'**
  String get importFailed;

  /// No description provided for @importIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The import stopped before the end. Import the file again to complete it.'**
  String get importIncomplete;

  /// No description provided for @importFileInvalid.
  ///
  /// In en, this message translates to:
  /// **'The file is not a valid export'**
  String get importFileInvalid;

  /// No description provided for @importFileUnsupported.
  ///
  /// In en, this message translates to:
  /// **'The file was created by a more recent version. Update the application.'**
  String get importFileUnsupported;

  /// No description provided for @importCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'The code is wrong or the data is damaged'**
  String get importCodeInvalid;

  /// No description provided for @exportToFile.
  ///
  /// In en, this message translates to:
  /// **'Save to file'**
  String get exportToFile;

  /// No description provided for @networkSend.
  ///
  /// In en, this message translates to:
  /// **'Send via Wi-Fi'**
  String get networkSend;

  /// No description provided for @networkReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive via Wi-Fi'**
  String get networkReceive;

  /// No description provided for @networkSendHelp.
  ///
  /// In en, this message translates to:
  /// **'On the other device, connected to the same network, open this page and choose \"Receive via Wi-Fi\". Then enter these values. Keep this window open.'**
  String get networkSendHelp;

  /// No description provided for @networkReceiveHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter the address and the code shown on the other device.'**
  String get networkReceiveHelp;

  /// No description provided for @networkAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get networkAddress;

  /// No description provided for @networkManyAddresses.
  ///
  /// In en, this message translates to:
  /// **'If the first address does not work, try the next one.'**
  String get networkManyAddresses;

  /// No description provided for @networkFieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get networkFieldRequired;

  /// No description provided for @networkWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other device...'**
  String get networkWaiting;

  /// No description provided for @networkDelivered.
  ///
  /// In en, this message translates to:
  /// **'Data sent. Complete the import on the other device, then close this window.'**
  String get networkDelivered;

  /// No description provided for @networkExpired.
  ///
  /// In en, this message translates to:
  /// **'Time is up: close this window and send the data again.'**
  String get networkExpired;

  /// No description provided for @networkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No local network found. Connect the device to the Wi-Fi and try again.'**
  String get networkUnavailable;

  /// No description provided for @networkAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'The address is not valid. Copy it exactly as shown on the other device.'**
  String get networkAddressInvalid;

  /// No description provided for @networkUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The other device does not answer. Check that both are on the same network, that the window on the other device is open and that no firewall blocks the connection.'**
  String get networkUnreachable;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @updateAutomaticCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates automatically'**
  String get updateAutomaticCheck;

  /// No description provided for @updateAutomaticCheckHelp.
  ///
  /// In en, this message translates to:
  /// **'Once a day the app asks GitHub for the latest version. No personal data is sent.'**
  String get updateAutomaticCheckHelp;

  /// No description provided for @updateInstalledVersion.
  ///
  /// In en, this message translates to:
  /// **'Installed version: {version}'**
  String updateInstalledVersion(String version);

  /// No description provided for @updateCheckNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get updateCheckNow;

  /// No description provided for @updateNotFound.
  ///
  /// In en, this message translates to:
  /// **'The app is up to date'**
  String get updateNotFound;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version available'**
  String get updateAvailable;

  /// No description provided for @updateVersions.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available. You have version {installed}.'**
  String updateVersions(String version, String installed);

  /// No description provided for @updateInstallHelp.
  ///
  /// In en, this message translates to:
  /// **'The app downloads the update and backs up your data, then Android asks you to confirm. At the end, open the app again.'**
  String get updateInstallHelp;

  /// No description provided for @updatePageHelp.
  ///
  /// In en, this message translates to:
  /// **'The download page opens in the browser. Create a backup before installing the new version.'**
  String get updatePageHelp;

  /// No description provided for @updateNotes.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateNotes;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateInstall;

  /// No description provided for @updateOpenPage.
  ///
  /// In en, this message translates to:
  /// **'Open the download page'**
  String get updateOpenPage;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading: {percent}%'**
  String updateDownloading(int percent);

  /// No description provided for @updateBackingUp.
  ///
  /// In en, this message translates to:
  /// **'Backing up your data...'**
  String get updateBackingUp;

  /// No description provided for @updateInstalling.
  ///
  /// In en, this message translates to:
  /// **'Confirm the installation in the Android window, then wait: the app closes by itself.'**
  String get updateInstalling;

  /// No description provided for @updateUnreachable.
  ///
  /// In en, this message translates to:
  /// **'GitHub does not answer. Check the internet connection and try again.'**
  String get updateUnreachable;

  /// No description provided for @updateDamaged.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file is not the published one and was deleted. Try again.'**
  String get updateDamaged;

  /// No description provided for @updateBackupFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup failed, so nothing was installed. Check the backup folder in the settings.'**
  String get updateBackupFailed;

  /// No description provided for @updateCancelled.
  ///
  /// In en, this message translates to:
  /// **'Installation cancelled or blocked by Android'**
  String get updateCancelled;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'The update was not installed. Try again, or download it from this page: {page}'**
  String updateFailed(String page);

  /// No description provided for @updatePageFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser did not open. Go to this page: {page}'**
  String updatePageFailed(String page);

  /// No description provided for @updateSettingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the choice'**
  String get updateSettingFailed;

  /// No description provided for @recoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your notes are locked'**
  String get recoveryTitle;

  /// No description provided for @recoveryHelp.
  ///
  /// In en, this message translates to:
  /// **'The app cannot read the key of the database. This happens if the system keyring is locked, or if the screen lock of the phone was removed. Your notes were not deleted.'**
  String get recoveryHelp;

  /// No description provided for @recoveryRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get recoveryRetry;

  /// No description provided for @recoveryRetryFailed.
  ///
  /// In en, this message translates to:
  /// **'The key is still not available'**
  String get recoveryRetryFailed;

  /// No description provided for @recoveryMasterPasswordHelp.
  ///
  /// In en, this message translates to:
  /// **'If trying again does not work, enter the master password chosen during registration.'**
  String get recoveryMasterPasswordHelp;

  /// No description provided for @recoveryUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get recoveryUnlock;

  /// No description provided for @recoveryWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'The master password does not open the database'**
  String get recoveryWrongPassword;

  /// No description provided for @recoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the operation. Try again.'**
  String get recoveryFailed;

  /// No description provided for @recoveryStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get recoveryStartOver;

  /// No description provided for @recoveryStartOverMessage.
  ///
  /// In en, this message translates to:
  /// **'You will register again with an empty database. Then you can restore a backup from the settings. The current database is not deleted: it is moved to another folder.'**
  String get recoveryStartOverMessage;

  /// No description provided for @recoveryScreenLockTitle.
  ///
  /// In en, this message translates to:
  /// **'Screen lock required'**
  String get recoveryScreenLockTitle;

  /// No description provided for @recoveryScreenLockHelp.
  ///
  /// In en, this message translates to:
  /// **'Android protects the key of your notes with the screen lock of the phone. Set a PIN, a pattern or a password in the Android settings, then come back here and try again. Notes already saved were not deleted.'**
  String get recoveryScreenLockHelp;

  /// No description provided for @autoLock.
  ///
  /// In en, this message translates to:
  /// **'Automatic lock'**
  String get autoLock;

  /// No description provided for @autoLockHelp.
  ///
  /// In en, this message translates to:
  /// **'Asks for the password after this time without using the app'**
  String get autoLockHelp;

  /// No description provided for @autoLockNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get autoLockNever;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String minutes(int count);

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'App locked'**
  String get lockTitle;

  /// No description provided for @lockHelp.
  ///
  /// In en, this message translates to:
  /// **'The app was not used for a while. Enter the account password to continue from where you were.'**
  String get lockHelp;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
