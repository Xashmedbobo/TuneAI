class CreditPackage {
  final String id;
  final String name;
  final int credits;
  final double price;
  final String currency;
  final bool isPopular;

  CreditPackage({
    required this.id,
    required this.name,
    required this.credits,
    required this.price,
    required this.currency,
    required this.isPopular,
  });

  factory CreditPackage.fromJson(Map<String, dynamic> json) {
    return CreditPackage(
      id: json['id'] as String,
      name: json['name'] as String,
      credits: json['credits'] as int? ?? 0,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'USD',
      isPopular: json['isPopular'] as bool? ?? false,
    );
  }
}
