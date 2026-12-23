import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/registration_service.dart';
import 'package:note_keeper/features/widgets/theme_mode_selector.dart';
import 'package:note_keeper/l10n/l10n.dart';

import '../../app/domain/registration_data.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  RegistrationPageState createState() => RegistrationPageState();
}

class RegistrationPageState extends State<RegistrationPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>(
    debugLabel: 'registrationForm',
  );
  static final _forbiddenCharacters = RegExp(r'[<>{}]');

  final ValueNotifier<bool> _isFormValid = ValueNotifier<bool>(false);

  RegistrationData registrationData = RegistrationData.empty();

  bool _btnCancelEnabled = true;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _obscureMasterPassword = true;
  bool _obscureConfirmMasterPassword = true;

  final _nameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _masterPasswordController = TextEditingController();
  final _confirmMasterPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _btnCancelEnabled = true;
    _obscurePassword = true;
    _obscureConfirmPassword = true;
    _obscureMasterPassword = true;
    _obscureConfirmMasterPassword = true;
  }

  ScaffoldMessengerState? _scaffoldMessenger;

  @override
  void dispose() {
    _nameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _masterPasswordController.dispose();
    _confirmMasterPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _scaffoldMessenger = ScaffoldMessenger.of(context);
    return Scaffold(
      appBar: AppBar(actions: const [ThemeModeSelector()]),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,

              child: Center(child: ConstrainedBox(
                // Constrain the width, but let the height adapt dynamically to the children
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        context.l10n.registrationTitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    // First Card: Profile Info
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            /// title
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                context.l10n.profileInformation,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),

                            // name controller
                            TextFormField(
                              decoration: InputDecoration(
                                hintText: context.l10n.firstNameHint,
                              ),
                              controller: _nameController,
                              validator: _validateName,
                              onChanged:(_)=> _validateForm(),
                            ),

                            const SizedBox(height: 16),

                            // last name controller
                            TextFormField(
                              decoration: InputDecoration(
                                hintText: context.l10n.lastNameHint,
                              ),
                              controller: _lastNameController,
                              validator: _validateLastName,
                              onChanged:(_)=> _validateForm(),
                            ),

                            const SizedBox(height: 16),

                            // email
                            TextFormField(
                              decoration: InputDecoration(
                                hintText: context.l10n.emailHint,
                              ),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              validator: _validateEmail,
                              onChanged:(_)=> _validateForm(),
                            ),

                            const SizedBox(height: 16),

                            _buildPasswordField(
                              hintText: context.l10n.passwordHint,
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              onToggleVisibility: () =>
                                  _obscurePassword = !_obscurePassword,
                              validator: _validatePassword,
                            ),

                            const SizedBox(height: 16),

                            _buildPasswordField(
                              hintText: context.l10n.confirmPasswordHint,
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              onToggleVisibility: () =>
                                  _obscureConfirmPassword =
                                      !_obscureConfirmPassword,
                              validator: _confirmPassword,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Second Card: Master Password
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Text(
                                context.l10n.masterPassword,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              context.l10n.masterPasswordInfo,
                              textAlign: TextAlign.center,
                            ),

                            const SizedBox(height: 16),

                            _buildPasswordField(
                              hintText: context.l10n.masterPasswordHint,
                              controller: _masterPasswordController,
                              obscureText: _obscureMasterPassword,
                              onToggleVisibility: () =>
                                  _obscureMasterPassword =
                                      !_obscureMasterPassword,
                              validator: _validateMasterPassword,
                            ),

                            const SizedBox(height: 16),

                            _buildPasswordField(
                              hintText: context.l10n.confirmMasterPasswordHint,
                              controller: _confirmMasterPasswordController,
                              obscureText: _obscureConfirmMasterPassword,
                              onToggleVisibility: () =>
                                  _obscureConfirmMasterPassword =
                                      !_obscureConfirmMasterPassword,
                              validator: _confirmMasterPassword,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Third Card: Action Buttons
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 16,
                          runSpacing: 8,
                          children: [

                            // register button
                            ValueListenableBuilder<bool>(
                              valueListenable: _isFormValid,
                              builder: (context, value, child) {
                                return ElevatedButton(
                                  onPressed: value  ? ()=>_submitRegistration(context) : null,
                                  child: Text(context.l10n.register),
                                );
                              }
                            ),
                            ElevatedButton(
                              onPressed: _btnCancelEnabled
                                  ? () => _formKey.currentState!.reset()
                                  : null,
                              child: Text(context.l10n.clear),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required String hintText,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    required FormFieldValidator<String> validator,
  }) {
    return TextFormField(
      decoration: InputDecoration(
        suffixIcon: IconButton(
          icon: Icon(obscureText ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(onToggleVisibility),
        ),
        hintText: hintText,
      ),
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      onChanged: (_) => _validateForm(),
    );
  }

  void _validateForm() {
    _isFormValid.value = _formKey.currentState?.validate() ?? false;
  }

  void _submitRegistration(BuildContext context) async {
    var result = await _registerAccount();
    if (result) {
      if(context.mounted) {
        context.go('/login');
      }
    }
  }

  String? _validateLastName(String? value) =>
      _validateText(value, emptyMessage: context.l10n.lastNameRequired);

  String? _validateName(String? value) =>
      _validateText(value, emptyMessage: context.l10n.firstNameRequired);

  String? _validateText(String? value, {required String emptyMessage}) {
    if (value == null || value.trim().isEmpty) {
      return emptyMessage;
    }
    if (_forbiddenCharacters.hasMatch(value)) {
      return context.l10n.forbiddenCharacters('< > { }');
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return context.l10n.emailRequired;
    }

    // validate email
    if (!EmailValidator.validate(value) ||
        _forbiddenCharacters.hasMatch(value)) {
      return context.l10n.emailInvalid;
    }

    //setState(() => registrationData.email = value.trim());
    //checkForEnableRegisterButton();
    return null;
  }

  ///
  /// Validate function for password
  ///
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return context.l10n.passwordRequired;
    }

    var isPasswordMeetCriteria = RegExp(
      r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&_])[A-Za-z\d@$!%*?&_]{8,}$',
    ).hasMatch(value);

    if (!isPasswordMeetCriteria) {
      return context.l10n.passwordCriteria;
    }

    //checkForEnableRegisterButton();
    return null;
  }

  ///
  /// Confirm Password validation function. It checks if the confirmed password matches the chosen password.
  ///
  ///
  String? _confirmPassword(String? value) {
    var chosePassword = _passwordController.text.trim();

    if (value == null || value.isEmpty) {
      return context.l10n.confirmPasswordRequired;
    }

    if (value != chosePassword) {
      return context.l10n.passwordsMismatch;
    }

    //checkForEnableRegisterButton();
    return null;
  }

  /// The master password follows the same criteria as the user password, but
  /// must be different: both are derived with the same algorithm and salt.
  String? _validateMasterPassword(String? value) {
    if (value == null || value.isEmpty) {
      return context.l10n.masterPasswordRequired;
    }

    if (value == _passwordController.text.trim()) {
      return context.l10n.masterPasswordMustDiffer;
    }

    return _validatePassword(value);
  }

  String? _confirmMasterPassword(String? value) {
    if (value == null || value.isEmpty) {
      return context.l10n.confirmMasterPasswordRequired;
    }

    if (value != _masterPasswordController.text.trim()) {
      return context.l10n.masterPasswordsMismatch;
    }

    return null;
  }

  Future<bool> _registerAccount() async {
    final l10n = context.l10n;
    try {
      if (!_formKey.currentState!.validate()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.formHasErrors),
          ),
        );
        return false;
      }

      setState(() {
        // Disable Register and Clear buttons
        _btnCancelEnabled = false;
      });

      _scaffoldMessenger?.showSnackBar(
        SnackBar(content: Text(l10n.processingData)),
      );

      registrationData.name = _nameController.text.trim();
      registrationData.lastname = _lastNameController.text.trim();
      registrationData.email = _emailController.text.trim();
      registrationData.password = _passwordController.text.trim();
      registrationData.passwordConfirmed = _confirmPasswordController.text.trim() == registrationData.password;
      registrationData.masterPassword = _masterPasswordController.text.trim();
      registrationData.masterPasswordConfirmed =
          _confirmMasterPasswordController.text.trim() ==
          registrationData.masterPassword;

      if (!registrationData.passwordConfirmed) {
        _scaffoldMessenger?.showSnackBar(
          SnackBar(content: Text(l10n.passwordsMismatch)),
        );
        return false;
      }
      // create account
      var accountService =  locator<IRegistrationService>();

      var isAccountCreated = await accountService.registerAccount(
        registrationData,
      );

      if (isAccountCreated) {
        _scaffoldMessenger?.showSnackBar(
          SnackBar(content: Text(l10n.accountCreated)),
        );
        _formKey.currentState!.reset();
        return true;
      }

      _scaffoldMessenger?.showSnackBar(
        SnackBar(content: Text(l10n.accountCreationFailed)),
      );
    } catch (e) {
      _scaffoldMessenger?.showSnackBar(
        SnackBar(content: Text(l10n.genericError(e))),
      );
    } finally {
      setState(() {
        // Re-enable Register and Clear buttons
        _btnCancelEnabled = true;
      });
    }

    return false;
  }
}
