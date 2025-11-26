class Transaction {
  final int fromUserId;
  final int toUserId;
  final double amount;

  Transaction({
    required this.fromUserId, 
    required this.toUserId, 
    required this.amount
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      fromUserId: json['fromUserId'],
      toUserId: json['toUserId'],
      amount: json['amount'].toDouble(),
    );
  }
}