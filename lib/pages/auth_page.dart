import 'package:economat/api/api_errors_handling/api_error_l10n.dart';
import 'package:economat/api/api_errors_handling/api_exception.dart';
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

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty || passwordController.text.trim().isEmpty) {
      setState(() => error = ApiException(ApiError.emptyFields));
      return;
    }

    setState(() {
      isLoading = true;
      error = null;
    });

    try {
      final loginData = await ApiService.login(
        email: emailController.text.trim(),
        password: passwordController.text,
      );

      final token = loginData['access'] as String;
      final user = await ApiService.getCurrentUser(token);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => UserPage(user:user, token: token),
        ),
      );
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
          controller: passwordController, onSubmitted: (_) => login(),),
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
  String? selected;
  final roles = ['Agent', 'Manager'];

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(t.name),
        TextField(
            decoration: InputDecoration(
              labelText: t.enter_name, border: OutlineInputBorder(),)
        ),
        const SizedBox(height: 32,),
        FieldLabel(t.email),
        TextField(
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: t.enter_mail, border: OutlineInputBorder(),)
        ),
        const SizedBox(height: 32,),
        FieldLabel(t.password),
        PasswordField(), // Password controller & submission tu add
        const SizedBox(height: 32,),
        FieldLabel(t.requested_role),
        DropdownButtonFormField<String>(
          initialValue: selected,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: "Role",
            border: OutlineInputBorder(),
          ),
          items: roles
              .map((o) => DropdownMenuItem(value: o, child: Text(o)))
              .toList(),
          onChanged: (v) => setState(() => selected = v),
        ),
        const SizedBox(height: 24,),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: null,
            child: /*isLoading
              ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2,),
          )
              : */
            Text(t.send_request),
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
                        duration: const Duration(milliseconds: 250),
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


class UserPage extends StatefulWidget {
  final Map<String, dynamic> user;
  final String token;
  const UserPage({super.key, required this.user, required this.token});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  bool isLoading = false;
  String? errorMessage;
  Object? error;

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> logout() async {
    setState(() => isLoading = true);
    try {
      await ApiService.logout(widget.token);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => AuthPage(),
        ),
      );
    } catch (e) {
      setState(() => error = e);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    final name = widget.user['name']?.toString() ?? '';
    final role = widget.user['role']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text("My Account")),
      body: Center(
        child: Column(
          children: [
            Text(
              'Hi, ${name.isEmpty ? 'user' : name} ! ${role.isEmpty ? 'unknown' : role}',
              style: const TextStyle(fontSize: 24),
            ),
            ElevatedButton(onPressed: isLoading ? null : logout, child: Text("LOG OUT")),
          ],
        ),
      ),
    );
  }
}