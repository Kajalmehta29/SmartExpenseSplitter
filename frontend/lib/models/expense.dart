class Expense {
  final int id;
  final String description;
  final double amount;
  final String payerName; // We will map this from the API

  Expense({
    required this.id, 
    required this.description, 
    required this.amount,
    required this.payerName,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    // The Java JSON has a nested "payer" object: { "payer": { "name": "Alice" } }
    return Expense(
      id: json['id'],
      description: json['description'],
      amount: json['amount'].toDouble(),
      payerName: json['payer']['name'], 
    );
  }
}