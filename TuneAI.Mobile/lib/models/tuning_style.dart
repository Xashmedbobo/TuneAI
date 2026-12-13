class TuningStyle {
  final String id;
  final String name;
  final String description;
  final String category;
  final String promptEnhancement;

  const TuningStyle({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.promptEnhancement,
  });

  factory TuningStyle.fromJson(Map<String, dynamic> json) {
    return TuningStyle(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      promptEnhancement: json['promptEnhancement'] as String? ?? '',
    );
  }
}
