import 'package:get_it/get_it.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/notifiers/note_category_notifier.dart';
import 'package:note_keeper/app/notifiers/note_groups_notifier.dart';
import 'package:note_keeper/app/repositories/account_repository.dart';
import 'package:note_keeper/app/repositories/groups_repository.dart';
import 'package:note_keeper/app/repositories/notes_repository.dart';
import 'package:note_keeper/app/services/account_copy_service.dart';
import 'package:note_keeper/app/services/account_deletion_service.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/auto_lock_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/clipboard_service.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/network_transfer_service.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/services/registration_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/app/services/transfer_service.dart';
import 'package:note_keeper/app/services/update_platform.dart';
import 'package:note_keeper/app/services/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../repositories/category_repository.dart';

// Create a global instance (or use GetIt.instance)
final locator = GetIt.instance;

void configureLocators() {
  locator.registerSingleton<ISettingsService>(SettingsService());
  locator.registerSingleton<IAutoLockService>(
    AutoLockService(settingsService: locator<ISettingsService>()),
  );

  locator.registerSingletonAsync<IStorageService>(() async {
    var storage = StorageService();
    await storage.build();
    return storage;
  });

  ////////////////// REPOSITORIES ///////////////////////////
  registerRepositories();

  /////// SERVICES /////////////////////////////////////////77
  registerServices();

  ////////////////////////////////////////////////////////////////////////

  /// Notifiers
  registerNotifier();
}

void registerNotifier() {
  locator.registerSingletonWithDependencies(
    () => AuthNotifier(),
    dependsOn: [IStorageService, IAccountService],
  );
  locator.registerSingleton<LoadingNotifier>(LoadingNotifier());
  locator.registerSingletonWithDependencies(
    () => NoteCategoryNotifier(locator<INoteCategoryRepository>()),
    dependsOn: [INoteCategoryRepository],
  );

  locator.registerSingletonWithDependencies(
    () => NoteGroupsNotifier(
      locator<INoteCategoryRepository>(),
      locator<INoteGroupRepository>(),
    ),
    dependsOn: [INoteCategoryRepository, INoteGroupRepository],
  );
}

/// On first launch there is no master password yet: the boxes are opened by
/// [IRegistrationService] once the user has chosen it.
Future<void> _openIfMasterPasswordExists(Future<void> Function() open) async {
  if (await locator<IStorageService>().isMasterPasswordExists()) {
    await open();
  }
}

void registerRepositories() {
  locator.registerSingletonAsync<IDatabaseService>(() async {
    final database = DatabaseService(
      storageService: locator<IStorageService>(),
    );
    await database.prepare();
    return database;
  }, dependsOn: [IStorageService]);

  locator.registerSingletonAsync<IAccountRepository>(() async {
    var repository = IAccountRepository.create(locator<IDatabaseService>());
    await _openIfMasterPasswordExists(repository.open);
    return repository;
  }, dependsOn: [IDatabaseService]);

  locator.registerSingletonAsync<INoteCategoryRepository>(() async {
    var repository = INoteCategoryRepository.create(
      locator<IDatabaseService>(),
    );
    await _openIfMasterPasswordExists(repository.open);
    return repository;
  }, dependsOn: [IDatabaseService]);

  locator.registerSingletonAsync<INoteGroupRepository>(() async {
    var repository = INoteGroupRepository.create(locator<IDatabaseService>());
    await _openIfMasterPasswordExists(repository.open);
    return repository;
  }, dependsOn: [IDatabaseService]);

  locator.registerSingletonAsync<INoteRepository>(() async {
    var repository = INoteRepository.create(
      locator<IDatabaseService>(),
      locator<IStorageService>(),
    );
    await _openIfMasterPasswordExists(repository.open);
    return repository;
  }, dependsOn: [IDatabaseService, IStorageService]);
}

/// Opens every box again, for example after a backup has closed them.
Future<void> openRepositories() async {
  await locator<IAccountRepository>().open();
  await locator<INoteCategoryRepository>().open();
  await locator<INoteGroupRepository>().open();
  await locator<INoteRepository>().open();
}

void registerServices() {
  locator.registerSingleton<IClipboardService>(ClipboardService());

  locator.registerSingleton<INetworkTransferService>(NetworkTransferService());

  locator.registerSingletonWithDependencies<IBackupService>(
    () => BackupService(
      storageService: locator<IStorageService>(),
      databaseService: locator<IDatabaseService>(),
      settingsService: locator<ISettingsService>(),
      accountRepository: locator<IAccountRepository>(),
      openDatabase: openRepositories,
    ),
    dependsOn: [
      IStorageService,
      IDatabaseService,
      IAccountRepository,
      INoteCategoryRepository,
      INoteGroupRepository,
      INoteRepository,
    ],
  );

  locator.registerSingletonWithDependencies<IAccountCopyService>(
    () => AccountCopyService(backupService: locator<IBackupService>()),
    dependsOn: [IBackupService],
  );

  locator.registerSingletonAsync<IUpdateService>(
    () async => UpdateService(
      preferences: await SharedPreferences.getInstance(),
      platform: UpdatePlatform(),
      createBackup: () =>
          locator<IBackupService>().createBackup(automatic: true),
    ),
    dependsOn: [IBackupService],
  );

  locator.registerSingletonWithDependencies<ITransferService>(
    () => TransferService(
      categoryRepository: locator<INoteCategoryRepository>(),
      groupRepository: locator<INoteGroupRepository>(),
      noteRepository: locator<INoteRepository>(),
    ),
    dependsOn: [INoteCategoryRepository, INoteGroupRepository, INoteRepository],
  );

  locator.registerSingletonWithDependencies<IAccountService>(
    () => IAccountService.init(
      storageService: locator<IStorageService>(),
      accountRepository: locator<IAccountRepository>(),
    ),
    dependsOn: [IStorageService, IAccountRepository],
  );

  locator.registerSingletonWithDependencies<IAccountDeletionService>(
    () => AccountDeletionService(
      accountService: locator<IAccountService>(),
      backupService: locator<IBackupService>(),
      databaseService: locator<IDatabaseService>(),
      storageService: locator<IStorageService>(),
      openDatabase: openRepositories,
    ),
    dependsOn: [
      IAccountService,
      IBackupService,
      IDatabaseService,
      IStorageService,
    ],
  );

  locator.registerSingletonWithDependencies<IRegistrationService>(
    () => RegistrationService(
      databaseService: locator<IDatabaseService>(),
      storageService: locator<IStorageService>(),
      accountRepository: locator<IAccountRepository>(),
      categoryRepository: locator<INoteCategoryRepository>(),
      groupRepository: locator<INoteGroupRepository>(),
      noteRepository: locator<INoteRepository>(),
    ),
    dependsOn: [
      IDatabaseService,
      IStorageService,
      IAccountRepository,
      INoteCategoryRepository,
      INoteGroupRepository,
      INoteRepository,
    ],
  );

  locator.registerSingletonWithDependencies<IRecoveryService>(
    () => RecoveryService(
      storageService: locator<IStorageService>(),
      databaseService: locator<IDatabaseService>(),
      accountService: locator<IAccountService>(),
      openDatabase: openRepositories,
    ),
    dependsOn: [IStorageService, IDatabaseService, IAccountService],
  );
}
