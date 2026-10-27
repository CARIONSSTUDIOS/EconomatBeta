import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/auth_widgets.dart';
import 'package:economat/l10n/app_localizations.dart';
import 'package:economat/theme.dart';
import '../api/locale_notifier.dart';
import 'package:flutter/material.dart';
import '../api/api_service.dart';


class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

/// Password field
class PasswordField extends StatefulWidget {
  const PasswordField({super.key, this.controller, this.onSubmitted});
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool hidden = true;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return TextField(
      controller: widget.controller,
      obscureText: hidden,
      onSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: t.enter_password,
        border: OutlineInputBorder(),
        suffixIcon: IconButton(
          onPressed: () => setState(() => hidden = !hidden),
          icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
        ),
      ),
    );
  }
}

/// FORMS
class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  Object? error;
  LogoutReason? notice;

  @override
  void initState() {
    super.initState();
    // Why we landed here (inactivity, expired session): shown once.
    notice = logoutReasonNotifier.value;
    logoutReasonNotifier.value = null;
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty || passwordController.text.isEmpty) {
      setState(() => error = ApiException(ApiError.emptyFields));
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
      notice = null;
    });

    try {
      final session = await ApiService.login(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      sessionController.value = session; // -> main.dart bascule vers AppShell
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }




  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(t.email),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: t.enter_mail, border: OutlineInputBorder(),),
        ),
        const SizedBox(height: 32),
        FieldLabel(t.password),
        PasswordField(
            controller: passwordController, onSubmitted: (_) => login()),
        if (notice != null && error == null) ...[
          const SizedBox(height: 16),
          Text(
            notice == LogoutReason.inactivity ? t.noticeInactivity : t.noticeSessionExpired,
            style: const TextStyle(color: kMuted),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 16),
          Text(
            t.apiError(error!),
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 24,),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isLoading ? null : login,
            child: isLoading
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2,),
            )
                : Text(t.login),
          ),
        ),
      ],
    );
  }
}

class SignUpForm extends StatefulWidget {
  const SignUpForm({super.key});

  @override
  State<SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<SignUpForm> {
  // Server values. Web labels "Agent"/"Gestionnaire" map to cook/econome;
  // the app shows its own role labels (roleCook / roleSteward).
  static const _roles = ['cook', 'econome'];

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  String role = 'cook'; // web default: "Agent"

  bool isLoading = false;
  bool sent = false;
  Object? error;

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => error = const ApiException(ApiError.emptyFields));
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
      sent = false;
    });

    try {
      await ApiService.requestAccount(name: name, email: email, password: password, role: role);
      if (!mounted) return;
      nameController.clear();
      emailController.clear();
      passwordController.clear();
      setState(() => sent = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  String _roleLabel(AppLocalizations t, String r) => r == 'econome' ? t.roleSteward : t.roleCook;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(t.name),
        TextField(
          controller: nameController,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          decoration: InputDecoration(labelText: t.enter_name, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 32),
        FieldLabel(t.email),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(labelText: t.enter_mail, border: const OutlineInputBorder()),
        ),
        const SizedBox(height: 32),
        FieldLabel(t.password),
        PasswordField(controller: passwordController, onSubmitted: (_) => submit()),
        const SizedBox(height: 32),
        FieldLabel(t.requested_role),
        DropdownButtonFormField<String>(
          initialValue: role,
          isExpanded: true,
          decoration: InputDecoration(labelText: t.role, border: const OutlineInputBorder()),
          items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(_roleLabel(t, r)))).toList(),
          onChanged: isLoading ? null : (v) => setState(() => role = v ?? role),
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          Text(t.apiError(error!), style: const TextStyle(color: Colors.red)),
        ],
        if (sent) ...[
          const SizedBox(height: 16),
          Text(t.requestSent, style: const TextStyle(color: kMuted)),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isLoading ? null : submit,
            child: isLoading
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(t.send_request),
          ),
        ),
      ],
    );
  }
}

class _AuthPageState extends State<AuthPage> {
  bool showLogin = true; // Show the Log In by default

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Language button, top right corner
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kInk,
                    side: const BorderSide(color: kLine),
                    shape: const RoundedRectangleBorder(),
                  ),
                  onPressed: () => localeNotifier.value = localeNotifier.value.languageCode == 'fr' ? const Locale('en') : const Locale('fr'),
                  child: Text(localeNotifier.value.languageCode == 'fr' ? 'EN' : 'FR'),
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(builder: (context, constraints) {
                final wide = constraints.maxWidth >= 800;

                final card = Container(
                  padding: EdgeInsets.all(wide ? 40 : 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: kLine),
                    boxShadow: const [
                      BoxShadow(color: Color(0x14000000), blurRadius: 40, offset: Offset(0, 16)),
                    ],
                  ),
                  child: Column(
                      children: [
                        AuthTabs(
                            showLogin: showLogin,
                            onChanged: (v) => setState(() => showLogin = v)
                        ),
                        const SizedBox(height: 32),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 0),
                          child: showLogin ? const LoginForm() : const SignUpForm(),
                        ),
                      ]),
                );

                return Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(wide ? 40 : 12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: wide
                          ? Row(children: [
                        const Expanded(flex: 5, child: BrandPanel()),
                        const SizedBox(width: 64),
                        Expanded(flex: 5, child: card),
                      ])
                          : Column(
                        children: [
                          card,
                          const SizedBox(height: 48),
                          const BrandPanel(),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            )],
        ),
      ),
    );
  }
}