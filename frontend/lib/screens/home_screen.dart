import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../services/api_service.dart';
import 'add_expense_screen.dart';
import 'settle_screen.dart';
import '../providers/user_provider.dart';

class HomeScreen extends ConsumerWidget {
  final int groupId;
  final String groupName;
  final String inviteCode; // <--- NEW: To display the code

  const HomeScreen({
    super.key, 
    required this.groupId, 
    required this.groupName,
    required this.inviteCode,
  });

  // --- FUNCTION 1: Add Member Dialog (By User ID) ---
  void _showAddMemberDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Member by ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Enter the User ID manually (or share the Invite Code in the Info menu!)."),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              decoration: const InputDecoration(hintText: 'User ID (e.g. 2)'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              int? userId = int.tryParse(controller.text);
              if (userId != null) {
                try {
                  await ref.read(apiServiceProvider).addMemberToGroup(groupId, userId);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User Added!')));
                    ref.refresh(groupMembersProvider(groupId)); // Refresh list
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                  }
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  // --- FUNCTION 2: Group Info (Invite Code + Member List + Leave) ---
  void _showGroupInfo(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allows sheet to be taller
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          expand: false,
          builder: (context, scrollController) {
            return Consumer(
              builder: (context, ref, child) {
                final membersAsync = ref.watch(groupMembersProvider(groupId));
                
                return Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // HEADER
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text("Group Info", style: Theme.of(context).textTheme.headlineSmall),
                          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close))
                        ],
                      ),
                      const Divider(),

                      // --- NEW: SHAREABLE INVITE CODE ---
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.deepPurple.shade50, 
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.deepPurple.shade200)
                        ),
                        child: Column(
                          children: [
                            const Text("INVITE CODE", style: TextStyle(color: Colors.grey, fontSize: 12, letterSpacing: 1.5)),
                            const SizedBox(height: 5),
                            SelectableText(
                              inviteCode,
                              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: 4, color: Colors.deepPurple),
                            ),
                            const SizedBox(height: 5),
                            const Text("Share this code with friends to join!", style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      // -----------------------------------

                      const Text("Members", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      
                      // MEMBER LIST
                      Expanded(
                        child: membersAsync.when(
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (e, s) => Center(child: Text("Error: $e")),
                          data: (members) {
                            if (members.isEmpty) return const Text("No members found.");
                            return ListView.builder(
                              controller: scrollController,
                              itemCount: members.length,
                              itemBuilder: (context, index) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(child: Text(members[index].name[0].toUpperCase())),
                                  title: Text(members[index].name),
                                  subtitle: Text(members[index].email), 
                                );
                              },
                            );
                          },
                        ),
                      ),

                      // LEAVE GROUP BUTTON
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade50, 
                            foregroundColor: Colors.red,
                            elevation: 0
                          ),
                          icon: const Icon(Icons.exit_to_app),
                          label: const Text("LEAVE GROUP"),
                          onPressed: () async {
                            bool? confirm = await showDialog(
                              context: context, 
                              builder: (ctx) => AlertDialog(
                                title: const Text("Leave Group?"),
                                content: const Text("Are you sure? You won't be able to see expenses anymore."),
                                actions: [
                                  TextButton(onPressed: ()=>Navigator.pop(ctx, false), child: const Text("Cancel")),
                                  TextButton(onPressed: ()=>Navigator.pop(ctx, true), child: const Text("Leave", style: TextStyle(color: Colors.red))),
                                ],
                              )
                            );

                            if (confirm == true) {
                              const storage = FlutterSecureStorage();
                              String? userIdStr = await storage.read(key: 'userId');
                              
                              if (userIdStr != null) {
                                int myId = int.parse(userIdStr);
                                try {
                                  await ref.read(apiServiceProvider).leaveGroup(groupId, myId);
                                  if (context.mounted) {
                                    Navigator.pop(context); // Close sheet
                                    Navigator.pop(context); // Close Home Screen
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                                  }
                                }
                              }
                            }
                          },
                        ),
                      )
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(groupName),
        actions: [
          // 1. Add Member (Manual ID)
          IconButton(
            icon: const Icon(Icons.person_add),
            tooltip: 'Add Member by ID',
            onPressed: () => _showAddMemberDialog(context, ref),
          ),
          // 2. Group Info (Invite Code)
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Group Info',
            onPressed: () => _showGroupInfo(context, ref),
          ),
          // 3. Settle Up
          IconButton(
            icon: const Icon(Icons.calculate),
            tooltip: 'Settle Up',
            onPressed: () {
               Navigator.push(
                context, 
                MaterialPageRoute(builder: (context) => SettleScreen(groupId: groupId))
              );
            },
          ),
        ],
      ),
      
      // ADD EXPENSE
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => AddExpenseScreen(groupId: groupId)
            ),
          );
        },
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      
     // ... AppBar and FloatingActionButton remain the same ...

      body: Consumer(
        builder: (context, ref, child) {
          final expensesAsync = ref.watch(expensesProvider(groupId));

          return expensesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Center(child: Text("Error: $e")),
            data: (expenses) {
              if (expenses.isEmpty) {
                return const Center(child: Text("No expenses yet. Add one!"));
              }
              
              return ListView.builder(
                itemCount: expenses.length,
                padding: const EdgeInsets.all(12),
                itemBuilder: (context, index) {
                  final expense = expenses[index];
                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.deepPurple,
                        child: Text(
                          expense.payerName[0].toUpperCase(), 
                          style: const TextStyle(color: Colors.white)
                        ),
                      ),
                      title: Text(expense.description, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("Paid by ${expense.payerName}"),
                      trailing: Text(
                        "₹${expense.amount}",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}