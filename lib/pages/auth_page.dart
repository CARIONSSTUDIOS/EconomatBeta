import 'package:economat/api/account_labels.dart';
import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/session.dart';
import 'package:economat/components/widgets/adaptive.dart';
import 'package:economat/components/widgets/auth_widgets.dart';
import 'package:economat/components/widgets/ui_kit.dart';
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
        hintText: t.enter_password,
        suffixIcon: IconButton(
          onPressed: () => setState(() => hidden = !hidden),
          icon: Icon(hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 18, color: kMuted),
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
              hintText: t.enter_mail),
        ),
        const SizedBox(height: 20),
        FieldLabel(t.password),
        PasswordField(
            controller: passwordController, onSubmitted: (_) => login()),
        if (notice != null && error == null) ...[
          const SizedBox(height: 16),
          Text(
            notice == LogoutReason.inactivity ? t.noticeInactivity : t.noticeSessionExpired,
            style: TextStyle(fontSize: 13, color: kInkSoft),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 16),
          Text(
            t.apiError(error!),
            style: TextStyle(fontSize: 13, color: kDanger),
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
          decoration: InputDecoration(hintText: t.enter_name),
        ),
        const SizedBox(height: 20),
        FieldLabel(t.email),
        TextField(
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(hintText: t.enter_mail),
        ),
        const SizedBox(height: 20),
        FieldLabel(t.password),
        PasswordField(controller: passwordController, onSubmitted: (_) => submit()),
        const SizedBox(height: 20),
        FieldLabel(t.requested_role),
        DropdownButtonFormField<String>(
          initialValue: role,
          isExpanded: true,
          decoration: const InputDecoration(),
          items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(roleLabel(t, r)))).toList(),
          onChanged: isLoading ? null : (v) => setState(() => role = v ?? role),
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          Text(t.apiError(error!), style: TextStyle(fontSize: 13, color: kDanger)),
        ],
        if (sent) ...[
          const SizedBox(height: 16),
          Text(t.requestSent, style: TextStyle(fontSize: 13, color: kInkSoft)),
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
    final isFr = localeNotifier.value.languageCode == 'fr';
    return Scaffold(
      body: SafeArea(
        child: Stack(children: [
          LayoutBuilder(builder: (context, constraints) {
            // Web: two columns from 1024 px (lg); below, the form first and the brand under it.
            final wide = constraints.maxWidth >= 1024;
            final roomy = constraints.maxWidth >= 640; // web sm:p-10

            final card = Container(
              padding: EdgeInsets.all(roomy ? 40 : 28),
              decoration: BoxDecoration(
                color: kPaper,
                border: Border.all(color: kLine),
                // Web --shadow-soft.
                boxShadow: [
                  BoxShadow(color: palette.panelShadow.withValues(alpha: 0.35), blurRadius: 50, spreadRadius: -36, offset: const Offset(0, 18)),
                ],
              ),
              child: Column(children: [
                AuthTabs(showLogin: showLogin, onChanged: (v) => setState(() => showLogin = v)),
                const SizedBox(height: 32),
                showLogin ? const LoginForm() : const SignUpForm(),
              ]),
            );

            // Dual screen: brand on the left screen, form on the right one.
            final hinge = verticalHinge(context);
            if (hinge != null && hinge.left < constraints.maxWidth) {
              Widget half(Widget child) => Center(
                child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(32, 72, 32, 48), child: child),
              );
              return Row(children: [
                SizedBox(width: hinge.left, child: half(const BrandPanel())),
                SizedBox(width: hinge.width),
                Expanded(child: half(ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: card))),
              ]);
            }

            return Center(
              child: SingleChildScrollView(
                // Extra top room on small screens for the language button.
                padding: EdgeInsets.fromLTRB(wide ? 48 : 24, wide ? 48 : 72, wide ? 48 : 24, 48),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1280),
                  child: wide
                      ? Row(children: [
                    const Expanded(child: BrandPanel()),
                    const SizedBox(width: 96),
                    ConstrainedBox(constraints: const BoxConstraints(minWidth: 380, maxWidth: 460), child: card),
                  ])
                      : Column(children: [
                    ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: card),
                    const SizedBox(height: 40),
                    const BrandPanel(),
                  ]),
                ),
              ),
            );
          }),
          // Language toggle, top right (shows the language it switches TO).
          Positioned(
            top: 16,
            right: 16,
            child: SquareIconButton(
              label: isFr ? 'EN' : 'FR',
              size: 40,
              tooltip: isFr ? 'Switch to English' : 'Passer en français',
              onTap: () => localeNotifier.value = isFr ? const Locale('en') : const Locale('fr'),
            ),
          ),
        ]),
      ),
    );
  }
}