import 'dart:convert';
import 'package:http/http.dart' as http;



class ApiService {
  // Replace the HTTPS or fixed IP later
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://192.168.1.15:8000',
  );

  static Future<void> checkConnection() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/health/'))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw Exception('Unreachable server (code ${response.statusCode}).');
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http
        .post(
      Uri.parse('$baseUrl/api/accounts/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    )
        .timeout(const Duration(seconds: 10));

    final body = _decode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        body['detail']?.toString() ?? 'Email or Password incorrect.',
      );
    }

    final token = body['access']?.toString();
    if (token == null || token.isEmpty) {
      throw Exception("The server did not return a connexion token.");
    }

    return body;
  }

  static Future<Map<String, dynamic>> getCurrentUser(String token) async {
    final response = await http
        .get(
      Uri.parse('$baseUrl/api/accounts/me/'),
      headers: {'Authorization': 'Bearer $token'},
    )
        .timeout(const Duration(seconds: 10));

    final body = _decode(response.body);

    if (response.statusCode != 200) {
      throw Exception(
        body['detail']?.toString() ?? 'Unable to retrieve user\'s information.',
      );
    }

    return body;
  }

  static Map<String, dynamic> _decode(String responseBody) {
    if (responseBody.isEmpty) return {};

    final decoded = jsonDecode(responseBody);

    return decoded is Map<String, dynamic>? decoded : {};
  }
}