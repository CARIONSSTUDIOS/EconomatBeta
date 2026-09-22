import 'dart:convert';
import 'package:economat/api/api_errors_handling/api_exception.dart';
import 'package:economat/api/utils/branding.dart';
import 'package:http/http.dart' as http;



class ApiService {
  // Replace the HTTPS or fixed IP later
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://192.168.1.3:8000',
  );

  static Future<void> checkConnection() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/health/'))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw ApiException(ApiError.serverUnreachable, statusCode: response.statusCode);
    }
  }

  static Future<Branding> getBrand() async {
    final response = await http
        .get(Uri.parse('$baseUrl/api/system/branding/'))
        .timeout(const Duration(seconds: 8));
    
    if (response.statusCode != 200) {
      throw ApiException(ApiError.brandingFetchFailed, statusCode: response.statusCode);
    }

    return Branding.fromJson(_decode(response.body));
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
      throw const ApiException(ApiError.invalidCredentials);
    }

    final token = body['access']?.toString();
    if (token == null || token.isEmpty) {
      throw const ApiException(ApiError.noToken);
    }

    return body;
  }

  static Future<void> logout(String token) async {
    final response = await http
      .post(
        Uri.parse('$baseUrl/api/accounts/logout/'),
      headers: {'Authorization': 'Bearer $token'},
      )
      .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw const ApiException(ApiError.logoutFailed);
    }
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
      throw const ApiException(ApiError.userFetchFailed);
    }

    return body;
  }

  static Map<String, dynamic> _decode(String responseBody) {
    if (responseBody.isEmpty) return {};

    final decoded = jsonDecode(responseBody);

    return decoded is Map<String, dynamic>? decoded : {};
  }
}