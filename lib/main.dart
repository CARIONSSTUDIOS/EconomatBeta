import 'package:flutter/material.dart';
import 'api/api_service.dart';
import 'pages/login.dart';


void main() {
  runApp(const EconomatApp());
}

class EconomatApp extends StatelessWidget {
  const EconomatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Economat',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const ConnectionCheckPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ConnectionCheckPage extends StatefulWidget {
  const ConnectionCheckPage({super.key});

  @override
  State<ConnectionCheckPage> createState() => _ConnectionCheckPageState();
}

class _ConnectionCheckPageState extends State<ConnectionCheckPage> {
  String? errorMessage;
  bool isChecking = true;

  @override
  void initState() {
    super.initState();
    checkServer();
  }

  Future<void> checkServer() async {
    setState(() {
      isChecking = true;
      errorMessage = null;
    });

    try {
      await ApiService.checkConnection();

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isChecking = false;
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: isChecking
            ? const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Connexion to the server...'),
              ],
            )
            : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  "Connexion to the server impossible",
                  style: TextStyle(fontSize: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  errorMessage ?? 'Unknown error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: checkServer,
                  icon: const Icon(Icons.refresh),
                  label: const Text("Retry"),
                ),
              ],
            ),
        ),
      ),
    );
  }
}