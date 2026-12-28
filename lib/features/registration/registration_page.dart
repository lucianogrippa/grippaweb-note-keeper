import 'package:email_validator/email_validator.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:note_keeper/app/providers/app_provider.dart';
import 'package:note_keeper/app/services/registration_service.dart';
import 'package:note_keeper/features/account_copy/account_receive_card.dart';
import 'package:note_keeper/features/widgets/auth_scaffold.dart';
import 'package:note_keeper/features/widgets/section_card.dart';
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

  /// Whether the page receives an account instead of creating one
  bool _receiving = false;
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
    return AuthScaffold(
      title: context.l10n.registrationTitle,
      maxWidth: 600,
      child: _receiving
          ? AccountReceiveCard(
              onCreateNew: () => setState(() => _receiving = false),
            )
          : _buildForm(context),
    );
  }

  Widget _buildForm(BuildContext context) => Form(
    key: _formKey,
    autovalidateMode: AutovalidateMode.onUserInteraction,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        OutlinedButton.icon(
          onPressed: _btnCancelEnabled
              ? () => setState(() => _receiving = true)
              : null,
          icon: const Icon(Icons.phonelink_setup),
          label: Text(context.l10n.accountReceive),
        ),
        SectionCard(
          icon: Icons.person_outline,
          title: context.l10n.profileInformation,
          children: [
            _buildTextField(
              label: context.l10n.firstNameHint,
              icon: Icons.badge_outlined,
              controller: _nameController,
              validator: _validateName,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              label: context.l10n.lastNameHint,
              icon: Icons.badge_outlined,
              controller: _lastNameController,
              validator: _validateLastName,
            ),
            const SizedBox(height: 16),
            _buildTextField(
              label: context.l10n.emailHint,
              icon: Icons.mail_outline,
              controller: _emailController,
              validator: _validateEmail,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            _buildPasswordField(
              label: context.l10n.passwordHint,
              controller: _passwordController,
              obscureText: _obscurePassword,
              onToggleVisibility: () => _obscurePassword = !_obscurePassword,
              validator: _validatePassword,
            ),
            const SizedBox(height: 16),
            _buildPasswordField(
              label: context.l10n.confirmPasswordHint,
              controller: _confirmPasswordController,
              obscureText: _obscureConfirmPassword,
              onToggleVisibility: () =>
                  _obscureConfirmPassword = !_obscureConfirmPassword,
              validator: _confirmPassword,
            ),
          ],
        ),
        SectionCard(
          icon: Icons.key_outlined,
          title: context.l10n.masterPassword,
          children: [
            Text(context.l10n.masterPasswordInfo),
            const SizedBox(height: 16),
            _buildPasswordField(
              label: context.l10n.masterPasswordHint,
              controller: _masterPasswordController,
              obscureText: _obscureMasterPassword,
              onToggleVisibility: () =>
                  _obscureMasterPassword = !_obscureMasterPassword,
              validator: _validateMasterPassword,
            ),
            const SizedBox(height: 16),
            _buildPasswordField(
              label: context.l10n.confirmMasterPasswordHint,
              controller: _confirmMasterPasswordController,
              obscureText: _obscureConfirmMasterPassword,
              onToggleVisibility: () => _obscureConfirmMasterPassword =
                  !_obscureConfirmMasterPassword,
              validator: _confirmMasterPassword,
            ),
          ],
        ),
        ValueListenableBuilder<bool>(
          valueListenable: _isFormValid,
          builder: (context, valid, _) => ElevatedButton(
            onPressed: valid ? () => _submitRegistration(context) : null,
            child: Text(context.l10n.register),
          ),
        ),
        OutlinedButton(
          onPressed: _btnCancelEnabled
              ? () => _formKey.currentState!.reset()
              : null,
          child: Text(context.l10n.clear),
        ),
      ],
    ),
  );

  Widget _buildTextField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    required FormFieldValidator<String> validator,
    TextInputType? keyboardType,
  }) => TextFormField(
    decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    controller: controller,
    keyboardType: keyboardType,
    validator: validator,
    onChanged: (_) => _validateForm(),
  );

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    required FormFieldValidator<String> validator,
  }) => TextFormField(
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.lock_outline),
      suffixIcon: IconButton(
        icon: Icon(
          obscureText
              ? Icons.visibility_off_outlined
              : Icons.visibility_outlined,
        ),
        onPressed: () => setState(onToggleVisibility),
      ),
    ),
    controller: controller,
    obscureText: obscureText,
    validator: validator,
    onChanged: (_) => _validateForm(),
  );

  void _validateForm() {
    _isFormValid.value = _formKey.currentState?.validate() ?? false;
  }

  void _submitRegistration(BuildContext context) async {
    var result = await _registerAccount();
    if (result) {
      if (context.mounted) {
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.formHasErrors)));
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
      registrationData.passwordConfirmed =
          _confirmPasswordController.text.trim() == registrationData.password;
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
      var accountService = locator<IRegistrationService>();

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
