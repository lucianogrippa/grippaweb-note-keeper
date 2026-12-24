import 'dart:async';

import 'package:flutter/material.dart';
import 'package:note_keeper/app/localization/locale_controller.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/providers/router_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/database_service.dart';
import 'package:note_keeper/app/services/backup_service.dart';
import 'package:note_keeper/app/services/settings_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/features/common/loading_overlay.dart';
import 'package:note_keeper/features/lock/inactivity_lock.dart';
import 'package:note_keeper/app/theme/app_theme.dart';
import 'package:note_keeper/app/theme/theme_controller.dart';
import 'package:note_keeper/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Main Application class using router provider
class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  late final _router = routerProvider();
  late final _themeController = locator<ThemeController>();
  late final _localeController = locator<LocaleController>();

  bool _isPageProtected() =>
      isProtectedRoute(_router.routerDelegate.currentConfiguration.uri.path);

  /// Completes when the login page has replaced the protected one.
  Future<void> _openLogin() async {
    await locator<AuthNotifier>().logout();
    final opened = Completer<void>();
    void check() {
      if (!_isPageProtected() && !opened.isCompleted) opened.complete();
    }

    _router.routerDelegate.addListener(check);
    _router.go('/login');
    check();
    await opened.future;
    _router.routerDelegate.removeListener(check);
    // The previous page is still visible during the transition
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }

  @override
  Widget build(BuildContext context) {
    return ThemeControllerScope(
      controller: _themeController,
      child: ListenableBuilder(
        listenable: Listenable.merge([_themeController, _localeController]),
        builder: (context, _) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: _router,
          title: 'Note Keeper',
          theme: AppTheme.create(Brightness.light),
          darkTheme: AppTheme.create(Brightness.dark),
          themeMode: _themeController.mode,
          locale: _localeController.locale,
          localeResolutionCallback: LocaleController.resolve,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => InactivityLock(
            isProtected: _isPageProtected,
            onSessionEnded: _openLogin,
            child: LoadingOverlay(child: child!),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }
}

void main() async {
  await _init();
  runApp(const MainApp());
}

Future<void> _init() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseService.init();

  configureLocators();

  await locator.allReady();

  await locator<ISettingsService>().load();
  if (locator<IStorageService>().isAvailable) {
    await locator<IAccountService>().endSessionIfTemporary();
  }
  await locator<IBackupService>().initialize();

  final preferences = await SharedPreferences.getInstance();
  locator.registerSingleton(ThemeController(preferences));
  locator.registerSingleton(LocaleController(preferences));
}
