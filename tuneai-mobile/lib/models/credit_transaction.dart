class CreditTransactionModel {
  final String id;
  final int amount;
  final String transactionType;
  final String description;
  final DateTime createdAtUtc;

  CreditTransactionModel({
    required this.id,
    required this.amount,
    required this.transactionType,
    required this.description,
    required this.createdAtUtc,
  });

  factory CreditTransactionModel.fromJson(Map<String, dynamic> json) {
    return CreditTransactionModel(
      id: json['id'] as String,
      amount: json['amount'] as int? ?? 0,
      transactionType: json['transactionType'] as String? ?? 'General',
      description: json['description'] as String? ?? '',
      createdAtUtc: DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
