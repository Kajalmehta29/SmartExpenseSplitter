import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'api_service.dart'; // To get the baseUrl logic

class AuthService {
  final _storage = const FlutterSecureStorage();
  final ApiService _apiService = ApiService(); // Just to access baseUrl

  // 1. LOGIN
  Future<bool> login(String email, String password) async {
    final url = Uri.parse('${_apiService.baseUrl}/auth/login');
    
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      String token = data['token'];
      String userId = data['userId'];
      String name = data['name'];

      // Save everything securely
      await _storage.write(key: 'token', value: token);
      await _storage.write(key: 'userId', value: userId);
      await _storage.write(key: 'name', value: name);
      return true;
    } else {
      return false; // Login failed
    }
  }

  // 2. SIGN UP
  Future<bool> signup(String name, String email, String password) async {
    final url = Uri.parse('${_apiService.baseUrl}/auth/signup');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password}),
    );
    return response.statusCode == 200;
  }

  // 3. LOGOUT
  Future<void> logout() async {
    await _storage.deleteAll();
  }

  // 4. GET TOKEN
  Future<String?> getToken() async {
    return await _storage.read(key: 'token');
  }
}