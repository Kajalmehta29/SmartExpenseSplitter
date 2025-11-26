import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_provider.dart';
import '../services/api_service.dart';
import '../models/transaction.dart';
import '../models/user.dart';

// Provider to fetch debts
final settlementProvider = FutureProvider.family<List<Transaction>, int>((ref, groupId) async {
  final api = ref.read(apiServiceProvider);
  return api.fetchSettlements(groupId);
});

class SettleScreen extends ConsumerWidget {
  final int groupId;
  const SettleScreen({super.key, required this.groupId});

  String getName(int id, List<User> users) {
    return users.firstWhere(
      (u) => u.id == id, 
      orElse: () => User(id: 0, name: 'Unknown', email: '')
    ).name;
  }

  // --- UPDATED FUNCTION: PARTIAL PAYMENT ---
  Future<void> _markAsPaid(BuildContext context, WidgetRef ref, Transaction t, String fromName, String toName) async {
    // Controller pre-filled with the full amount
    final amountController = TextEditingController(text: t.amount.toString());

    bool? confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Record Payment"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("$fromName is paying $toName."),
            const SizedBox(height: 10),
            const Text("Enter Amount:", style: TextStyle(fontWeight: FontWeight.bold)),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                prefixText: "₹ ",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white), 
            child: const Text("Pay"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      double? payAmount = double.tryParse(amountController.amountTextCleaned);
      
      if (payAmount == null || payAmount <= 0) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid Amount')));
        return;
      }

      try {
        // Record the payment as an expense
        await ref.read(apiServiceProvider).addExpense(
          "Partial Payment",      // Description
          payAmount,              // The amount entered by user
          t.fromUserId,           // Payer (The Debtor)
          [t.toUserId],           // Receiver (The Creditor)
          groupId,                // Group
          null,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Paid ₹$payAmount!')));
          ref.refresh(settlementProvider(groupId)); // Refresh graph
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(userListProvider);
    final settlementsAsync = ref.watch(settlementProvider(groupId));

    return Scaffold(
      appBar: AppBar(title: const Text('Settle Debts')),
      body: usersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (users) {
          return settlementsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (transactions) {
              
              if (transactions.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.check_circle, size: 80, color: Colors.green),
                      SizedBox(height: 10),
                      Text("All settled up!", style: TextStyle(fontSize: 20)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: transactions.length,
                itemBuilder: (context, index) {
                  final t = transactions[index];
                  final fromName = getName(t.fromUserId, users);
                  final toName = getName(t.toUserId, users);

                  return Card(
                    elevation: 3,
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(fromName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    const Icon(Icons.arrow_right_alt, color: Colors.grey),
                                    Text(toName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "owes ₹${t.amount}",
                                  style: const TextStyle(color: Colors.red, fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                          
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
                            ),
                            // Pass names to the function for the dialog
                            onPressed: () => _markAsPaid(context, ref, t, fromName, toName),
                            child: const Text("PAY"),
                          ),
                        ],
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

// Small helper extension to clean text (optional, but safe)
extension on TextEditingController {
  String get amountTextCleaned => text.replaceAll(RegExp(r'[^0-9.]'), '');
}