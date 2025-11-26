import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_provider.dart';
import '../models/user.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  final int groupId; // Passed from Home Screen
  const AddExpenseScreen({super.key, required this.groupId});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  int? _selectedPayerId;
  
  // EQUAL SPLIT STATE
  final Set<int> _selectedSplitIds = {}; 

  // UNEQUAL SPLIT STATE
  bool _isUnequalSplit = false; 
  final Map<int, TextEditingController> _exactAmountControllers = {};

  bool _isSubmitting = false;

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose(); // Fixed: Dispose the main amount controller
    // Fixed: Use correct map name
    for (var controller in _exactAmountControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submitExpense() async {
    if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense Added!')));
        
        // REFRESH THE HOME LIST
        ref.refresh(expensesProvider(widget.groupId)); // <--- ADD THIS
      }
    if (!_formKey.currentState!.validate()) return;
    if (_selectedPayerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select who paid')));
      return;
    }

    // Logic for Unequal Split
    Map<int, double>? exactSplitsMap;
    
    if (_isUnequalSplit) {
      double totalInput = 0;
      exactSplitsMap = {};
      
      // FIXED: Use .entries instead of .entrySet (Dart syntax)
      for (var entry in _exactAmountControllers.entries) {
        if (entry.value.text.isNotEmpty) {
           double val = double.tryParse(entry.value.text) ?? 0.0;
           if (val > 0) {
             exactSplitsMap[entry.key] = val;
             totalInput += val;
           }
        }
      }

      // Validate Math
      double totalBill = double.parse(_amountController.text);
      if ((totalInput - totalBill).abs() > 1.0) { // Allow tiny error
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Split total ($totalInput) does not match Bill Amount ($totalBill)'),
          backgroundColor: Colors.red,
        ));
        return;
      }
    } else {
      // Logic for Equal Split
      if (_selectedSplitIds.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select at least one person')));
        return;
      }
    }

    setState(() => _isSubmitting = true);

    try {
      final api = ref.read(apiServiceProvider);
      await api.addExpense(
        _descController.text,
        double.parse(_amountController.text),
        _selectedPayerId!,
        _selectedSplitIds.toList(), // Used for Equal
        widget.groupId,
        exactSplitsMap, // Used for Unequal (null if Equal)
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Expense Added!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
final userListAsync = ref.watch(groupMembersProvider(widget.groupId));
    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: userListAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
          data: (users) {
            
            // Initialize controllers for new users
            for (var user in users) {
              if (!_exactAmountControllers.containsKey(user.id)) {
                _exactAmountControllers[user.id] = TextEditingController();
              }
            }

            return Form(
              key: _formKey,
              child: ListView(
                children: [
                  // 1. Basic Info
                  TextFormField(
                    controller: _descController,
                    decoration: const InputDecoration(labelText: 'Description', icon: Icon(Icons.description)),
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: _amountController,
                    decoration: const InputDecoration(labelText: 'Amount', icon: Icon(Icons.attach_money)),
                    keyboardType: TextInputType.number,
                    validator: (v) => v!.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 20),

                  // 2. Who Paid?
                  DropdownButtonFormField<int>(
                    value: _selectedPayerId,
                    decoration: const InputDecoration(labelText: 'Who Paid?', icon: Icon(Icons.person)),
                    items: users.map((u) => DropdownMenuItem(value: u.id, child: Text(u.name))).toList(),
                    onChanged: (val) => setState(() => _selectedPayerId = val),
                  ),
                  const SizedBox(height: 20),

                  // 3. SPLIT TYPE TOGGLE
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Split Type:", style: TextStyle(fontWeight: FontWeight.bold)),
                      ToggleButtons(
                        isSelected: [!_isUnequalSplit, _isUnequalSplit],
                        onPressed: (index) {
                          setState(() {
                            _isUnequalSplit = index == 1;
                          });
                        },
                        children: const [
                          Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text("Equal")),
                          Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text("Exact")),
                        ],
                      ),
                    ],
                  ),
                  const Divider(),

                  // 4. DYNAMIC LIST
                  ...users.map((user) {
                    if (_isUnequalSplit) {
                      // MODE B: EXACT AMOUNTS
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Row(
                          children: [
                            Expanded(child: Text(user.name)),
                            SizedBox(
                              width: 100,
                              child: TextField(
                                controller: _exactAmountControllers[user.id],
                                decoration: const InputDecoration(hintText: '0.0', border: OutlineInputBorder()),
                                keyboardType: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                      );
                    } else {
                      // MODE A: EQUAL CHECKBOXES
                      return CheckboxListTile(
                        title: Text(user.name),
                        value: _selectedSplitIds.contains(user.id),
                        onChanged: (selected) {
                          setState(() {
                            selected! ? _selectedSplitIds.add(user.id) : _selectedSplitIds.remove(user.id);
                          });
                        },
                      );
                    }
                  }).toList(),

                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitExpense,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple, 
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(15)
                    ),
                    child: _isSubmitting ? const CircularProgressIndicator() : const Text("SAVE"),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}