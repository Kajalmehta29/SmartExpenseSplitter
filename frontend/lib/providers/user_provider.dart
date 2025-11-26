import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../models/expense.dart';
// 1. Create the Service Provider (Read-only)
final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

// 2. Create the Data Provider (Async)
// This automatically handles "Loading", "Error", and "Data" states!
final userListProvider = FutureProvider<List<User>>((ref) async {
  final apiService = ref.read(apiServiceProvider);
  return apiService.fetchUsers();
});
// Fetch ONLY members of a specific group
final groupMembersProvider = FutureProvider.family<List<User>, int>((ref, groupId) async {
  final api = ref.read(apiServiceProvider);
  return api.fetchGroupMembers(groupId);
});
final expensesProvider = FutureProvider.family<List<Expense>, int>((ref, groupId) async {
  final api = ref.read(apiServiceProvider);
  return api.fetchExpenses(groupId);
});