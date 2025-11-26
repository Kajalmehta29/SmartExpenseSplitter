import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';
import '../models/group.dart';
import '../models/transaction.dart';
import '../models/expense.dart';

class ApiService {
  final _storage = const FlutterSecureStorage();

  // 1. Base URL Logic
  String get baseUrl {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8080/api';
    } else {
      return 'http://localhost:8080/api';
    }
  }

  // 2. HELPER: Get Security Headers (The "Passport")
  Future<Map<String, String>> _getHeaders() async {
    String? token = await _storage.read(key: 'token');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token', 
    };
  }

  // --- GROUP APIs ---

  // Get All Groups
  Future<List<Group>> fetchGroups() async {
    final response = await http.get(
      Uri.parse('$baseUrl/groups'),
      headers: await _getHeaders(), // <--- SECURE
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((item) => Group.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load groups: ${response.statusCode}');
    }
  }

  // Create a Group
  Future<void> createGroup(String name) async {
    final response = await http.post(
      Uri.parse('$baseUrl/groups'),
      headers: await _getHeaders(), // <--- SECURE
      body: jsonEncode({'name': name}),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to create group');
    }
  }

  // Add Member to Group
  Future<void> addMemberToGroup(int groupId, int userId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/groups/$groupId/add-member/$userId'),
      headers: await _getHeaders(), // <--- SECURE
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to add member');
    }
  }

  // --- USER APIs ---

  // Get Users (Needed for Dropdowns)
  Future<List<User>> fetchUsers() async {
    final response = await http.get(
      Uri.parse('$baseUrl/users'),
      headers: await _getHeaders(), // <--- SECURE (This was likely missing!)
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((dynamic item) => User.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load users');
    }
  }

  // --- EXPENSE APIs ---

  // Add Expense
  Future<void> addExpense(
      String desc, 
      double amount, 
      int payerId, 
      List<int> splitOn, 
      int groupId, 
      Map<int, double>? exactSplits
  ) async {
    
    final response = await http.post(
      Uri.parse('$baseUrl/expenses'),
      headers: await _getHeaders(), // <--- SECURE
      body: jsonEncode({
        'description': desc,
        'amount': amount,
        'payerId': payerId,
        'groupId': groupId,
        'splitOn': splitOn,
        'exactSplits': exactSplits?.map((key, value) => MapEntry(key.toString(), value))
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to add expense: ${response.body}');
    }
  }

  // Get Settlements
  Future<List<Transaction>> fetchSettlements(int groupId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/expenses/settle/$groupId'),
      headers: await _getHeaders(), // <--- SECURE
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((item) => Transaction.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load settlements');
    }
  }
  // Get Members of a specific Group
  // We fetch the whole group, then extract the 'members' list
  Future<List<User>> fetchGroupMembers(int groupId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/groups/$groupId'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      // The JSON looks like { "id": 1, "name": "Goa", "members": [...] }
      List<dynamic> membersJson = body['members']; 
      return membersJson.map((item) => User.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load group members');
    }
  }

  // Leave Group
  Future<void> leaveGroup(int groupId, int userId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/groups/$groupId/remove-member/$userId'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to leave group');
    }
  }
  // Join Group via Code
  Future<void> joinGroup(String code) async {
    final response = await http.post(
      Uri.parse('$baseUrl/groups/join/$code'),
      headers: await _getHeaders(),
    );

    if (response.statusCode != 200) {
      throw Exception('Invalid Code or Failed to Join');
    }
  }
  // Get Expenses for a specific Group
  // Note: You need to create this API in Java Backend first! (See Step 2.5 below)
  Future<List<Expense>> fetchExpenses(int groupId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/expenses/group/$groupId'),
      headers: await _getHeaders(),
    );

    if (response.statusCode == 200) {
      List<dynamic> body = jsonDecode(response.body);
      return body.map((item) => Expense.fromJson(item)).toList();
    } else {
      throw Exception('Failed to load expenses');
    }
  }
}