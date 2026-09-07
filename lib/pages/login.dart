import 'package:flutter/material.dart';
import '../api/api_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  String? errorMessage;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (emailController.text.trim().isEmpty || passwordController.text.trim().isEmpty) {
      setState(() => errorMessage = 'Fill up all the fields.');
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final loginData = await ApiService.login(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      final token = loginData['access'] as String;
      final user = await ApiService.getCurrentUser(token);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => UserPage(user:user),
        ),
      );
    } catch (error) {
      setState(() => errorMessage = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Log In')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  onSubmitted: (_) => login(),
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : login,
                    child: isLoading
                      ? const SizedBox(
                        height: 20,
                        width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Text("Log In"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class UserPage extends StatelessWidget {
  final Map<String, dynamic> user;

  const UserPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final name = user['name']?.toString() ?? '';
    final role = user['role']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text("My Account")),
      body: Center(
        child: Text(
          'Hi, ${name.isEmpty ? 'user' : name} ! ${role.isEmpty ? 'unknown' : role}',
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}