import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // For Logout
import '../models/group.dart';
import '../services/api_service.dart';
import '../providers/user_provider.dart';
import 'home_screen.dart';
import 'login_screen.dart'; // To navigate back on logout

// Provider to fetch groups
final groupListProvider = FutureProvider<List<Group>>((ref) async {
  final api = ref.read(apiServiceProvider);
  return api.fetchGroups();
});

class GroupListScreen extends ConsumerWidget {
  const GroupListScreen({super.key});

  // LOGIC: Show Dialog to Create Group
  void _showAddGroupDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Group'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Group Name (e.g. Goa Trip)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                try {
                  await ref.read(apiServiceProvider).createGroup(controller.text);
                  ref.refresh(groupListProvider); // Reload list
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(groupListProvider);

    return Scaffold(
      // 1. APP BAR with LOGOUT
      appBar: AppBar(
        title: const Text('My Groups'),
        actions: [
          // JOIN BUTTON
          TextButton.icon(
            icon: const Icon(Icons.group_add, color: Colors.deepPurple),
            label: const Text("JOIN", style: TextStyle(color: Colors.deepPurple)),
            onPressed: () => _showJoinGroupDialog(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              // Clear token
              const storage = FlutterSecureStorage();
              await storage.deleteAll();
              
              // Go to Login
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          )
        ],
      ),

      // 2. THE MISSING BUTTON (Floating Action Button)
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddGroupDialog(context, ref),
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, color: Colors.white),
      ),

      // 3. THE LIST OF GROUPS
      body: groupsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
        data: (groups) {
          if (groups.isEmpty) return const Center(child: Text("No groups yet. Create one!"));
          
          return ListView.builder(
            itemCount: groups.length,
            padding: const EdgeInsets.all(8),
            itemBuilder: (context, index) {
              final group = groups[index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepPurple.shade100,
                    child: Text(group.name[0].toUpperCase()),
                  ),
                  title: Text(group.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    // Navigate to expenses for THIS group
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => HomeScreen(
                          groupId: group.id, 
                          groupName: group.name,
                          inviteCode: group.inviteCode, // <--- PASS IT HERE
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
  void _showJoinGroupDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Join Group'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Enter Invite Code (e.g. A1B2C)'),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                try {
                  await ref.read(apiServiceProvider).joinGroup(controller.text.toUpperCase());
                  ref.refresh(groupListProvider); // Refresh list
                  if (context.mounted) Navigator.pop(context);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid Code')));
                }
              }
            },
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }
}