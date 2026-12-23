import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/domain/auth_state.dart';
import 'package:note_keeper/app/notifiers/auth_notifier.dart';
import 'package:note_keeper/app/notifiers/loading_notifier.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/features/widgets/theme_mode_selector.dart';
import 'package:note_keeper/l10n/l10n.dart';

class LoginPage extends StatefulWidget {



  const LoginPage({super.key});

  @override
  LoginPageState createState() => LoginPageState();

}
class LoginPageState extends State<LoginPage>{

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>(debugLabel: 'loginForm');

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
    _loginFailed.value =
        actualStatus.status == AuthStatus.authenticationError;


    return Scaffold(
      appBar: AppBar(actions: const [ThemeModeSelector()]),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
        child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 480,
                minHeight: (constraints.maxHeight - 40).clamp(0, double.infinity),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 25,
                children: [

                  Text(context.l10n.loginTitle,style: TextStyle(fontSize: 22)),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                        child: TextFormField(
                          key: Key('usernameField'),
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(hintText: context.l10n.emailHint),
                          controller: _emailController,
                          validator: _validateEmail,
                          onChanged:  (value) => _validateForm(),
                        ),
                      ),

                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: TextFormField(
                      decoration: InputDecoration(
                        suffixIcon: ValueListenableBuilder(
                          valueListenable: _obscurePassword,
                          builder: (context, value, child) {
                            return IconButton(
                              icon: Icon(
                                value
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePassword.value = !_obscurePassword.value;
                                });
                              },
                            );
                          }
                        ),
                        hintText: context.l10n.passwordHint,
                      ),
                      key: Key('passwordField'),
                      validator: _validatePassword,
                      obscureText: _obscurePassword.value,
                      controller: _passwordController,
                      onChanged:  (value) => _validateForm(),
                    ),
                  ),

                  ValueListenableBuilder(
                    valueListenable: _formValid,
                    builder: (context, value, child) {
                      return ElevatedButton(
                        onPressed: value ? () {
                          loadingNotifier.show();
                          Future.delayed(const Duration(seconds: 1), () {
                            _login();
                          });

                        } : null,
                        child: Text(context.l10n.login),
                      );
                    }
                  ),
                  ValueListenableBuilder(
                    valueListenable: _loginFailed,
                    builder: (context, value, child) {
                      if (value) {
                        return Text(
                          context.l10n.invalidCredentials,
                          style: TextStyle(color: Theme.of(context).colorScheme.error),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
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
    await authNotifier.authenticate(
      username,
      password
    );

    if (!mounted) {
      loadingNotifier.hide();
      return;
    }

    final authStatus = authNotifier.state.status;

    if(authStatus == AuthStatus.authenticated) {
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