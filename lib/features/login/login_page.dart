import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/features/widgets/auth_scaffold.dart';
import 'package:note_keeper/l10n/l10n.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  LoginPageState createState() => LoginPageState();
}

class LoginPageState extends State<LoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>(
    debugLabel: 'loginForm',
  );

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _formValid = ValueNotifier<bool>(false);

  final ValueNotifier<bool> _obscurePassword = ValueNotifier<bool>(true);

  final ValueNotifier<bool> _loginFailed = ValueNotifier<bool>(false);
  final loadingNotifier = locator<LoadingNotifier>();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _isLoading.dispose();
    _formValid.dispose();
    _obscurePassword.dispose();
    _loginFailed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var authNotifier = locator<AuthNotifier>();

    var actualStatus = authNotifier.state;
    _loginFailed.value = actualStatus.status == AuthStatus.authenticationError;

    return AuthScaffold(
      title: context.l10n.loginTitle,
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                TextFormField(
                  key: const Key('usernameField'),
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: context.l10n.emailHint,
                    prefixIcon: const Icon(Icons.mail_outline),
                  ),
                  controller: _emailController,
                  validator: _validateEmail,
                  onChanged: (value) => _validateForm(),
                ),
                ValueListenableBuilder(
                  valueListenable: _obscurePassword,
                  builder: (context, obscure, _) => TextFormField(
                    key: const Key('passwordField'),
                    decoration: InputDecoration(
                      labelText: context.l10n.passwordHint,
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () => _obscurePassword.value = !obscure,
                      ),
                    ),
                    validator: _validatePassword,
                    obscureText: obscure,
                    controller: _passwordController,
                    onChanged: (value) => _validateForm(),
                  ),
                ),
                ListenableBuilder(
                  listenable: Listenable.merge([_formValid, _loginFailed]),
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      if (_loginFailed.value)
                        Text(
                          context.l10n.invalidCredentials,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ElevatedButton(
                        onPressed: _formValid.value
                            ? () {
                                loadingNotifier.show();
                                Future.delayed(
                                  const Duration(seconds: 1),
                                  _login,
                                );
                              }
                            : null,
                        child: Text(context.l10n.login),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _validateForm() {
    _formValid.value = _formKey.currentState?.validate() ?? false;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return context.l10n.emailRequired;
    }

    // validate email
    if (!EmailValidator.validate(value)) {
      return context.l10n.emailInvalid;
    }
    // Add more email validation logic if needed
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return context.l10n.passwordRequired;
    }
    // Add more password validation logic if needed
    return null;
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      loadingNotifier.hide();
      return;
    }

    String username = _emailController.text.trim();
    String password = _passwordController.text.trim();

    var authNotifier = locator<AuthNotifier>();
    await authNotifier.authenticate(username, password);

    if (!mounted) {
      loadingNotifier.hide();
      return;
    }

    final authStatus = authNotifier.state.status;

    if (authStatus == AuthStatus.authenticated) {
      // Navigate to the desired route
      context.go('/home');
      return;
    }

    loadingNotifier.hide();
    _loginFailed.value = authStatus == AuthStatus.authenticationError;

    // reset form
    _formKey.currentState?.reset();
  }
}
