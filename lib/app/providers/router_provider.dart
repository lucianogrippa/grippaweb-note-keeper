import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/account_service.dart';
import 'package:note_keeper/app/services/recovery_service.dart';
import 'package:note_keeper/app/services/storage_service.dart';
import 'package:note_keeper/features/common/loading_overlay.dart';
import 'package:note_keeper/features/home/groups_page.dart';
import 'package:note_keeper/features/home/home_page.dart';
import 'package:note_keeper/features/home/notes_page.dart';
import 'package:note_keeper/features/login/login_page.dart';
import 'package:note_keeper/features/recovery/recovery_page.dart';
import 'package:note_keeper/features/registration/registration_page.dart';
import 'package:note_keeper/features/settings/settings_page.dart';
import 'package:note_keeper/features/transfer/transfer_page.dart';


final Map<String, bool> routesAuthList = {
  "/login": false, // no need protection by session
  "/login-error": false,
  '/recovery': false,
  '/home': true,
  '/groups': true,
  '/notes': true,
  '/settings': true,
  '/transfer': true,
};

/// Whether the page at [location] needs a session.
bool isProtectedRoute(String location) => routesAuthList.entries
    .firstWhere(
      (entry) => location.contains(entry.key),
      orElse: () => const MapEntry('', false),
    )
    .value;

/// define route for entire application
GoRouter routerProvider() {
  final notifier = locator<AuthNotifier>();

  final storageService = locator<IStorageService>();
  final accountService = locator<IAccountService>();
  final recoveryService = locator<IRecoveryService>();
  final loadingNotifier = locator<LoadingNotifier>();

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: notifier,
    redirect: (context, state) async {

      loadingNotifier.show();

      // Before the registration, which would replace the database
      if (await recoveryService.isNeeded()) {
        loadingNotifier.hide();
        return '/recovery';
      }
      if (state.matchedLocation == '/recovery') {
        loadingNotifier.hide();
        return '/home';
      }

      if(!await storageService.isMasterPasswordExists()) {
        loadingNotifier.hide();
        // go to registration page if master password is not set
        return '/registration';
      }

      final isAccountExists = await accountService.isAccountExists();

      if(!isAccountExists && state.matchedLocation != '/registration') {
        loadingNotifier.hide();
        return '/registration';
      }

      // before switch route check if the application is authenticated
      final authState = await accountService.checkSessionFromStoredToken();

      final loggedIn = authState.status == AuthStatus.authenticated;

      final needAuth = isProtectedRoute(state.matchedLocation);

      if (needAuth && !loggedIn) {

        loadingNotifier.hide();
        return '/login';
      }


      loadingNotifier.hide();
      return null;
    },
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return LoadingOverlay(
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) =>  HomePage(),
          ),
          GoRoute(path: '/groups/:categoryId', builder: (_, state) {
            final categoryId = state.pathParameters['categoryId']!;
            return GroupsPage(categoryId: categoryId);
          }),
          GoRoute(path: '/notes/:groupId', builder: (_, state) {
            return NotesPage(
              groupId: state.pathParameters['groupId']!,
              noteId: state.uri.queryParameters['note'],
            );
          }),
          GoRoute(path: '/settings', builder: (_, _) => SettingsPage()),
          GoRoute(path: '/recovery', builder: (_, _) => const RecoveryPage()),
          GoRoute(path: '/transfer', builder: (_, _) => const TransferPage()),
          GoRoute(
            path: '/login',
            builder: (_, _) =>  LoginPage(),
          ),
          GoRoute(
              path: '/registration',
              builder: (_, _) => RegistrationPage())
        ]),
    ],
  );
}