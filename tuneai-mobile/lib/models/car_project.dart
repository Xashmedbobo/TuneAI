class CarProject {
  final String id;
  final String userId;
  final String title;
  final String make;
  final String model;
  final int? year;
  final bool hasOriginalImage;
  final String? originalImageContentType;
  final int? originalImageSizeBytes;
  final String? notes;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;

  CarProject({
    required this.id,
    required this.userId,
    required this.title,
    required this.make,
    required this.model,
    this.year,
    this.hasOriginalImage = false,
    this.originalImageContentType,
    this.originalImageSizeBytes,
    this.notes,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  factory CarProject.fromJson(Map<String, dynamic> json) {
    return CarProject(
      id: json['id'] as String,
      userId: json['userId'] as String,
      title: json['title'] as String,
      make: json['make'] as String,
      model: json['model'] as String,
      year: json['year'] as int?,
      hasOriginalImage: json['hasOriginalImage'] as bool? ?? false,
      originalImageContentType: json['originalImageContentType'] as String?,
      originalImageSizeBytes: json['originalImageSizeBytes'] as int?,
      notes: json['notes'] as String?,
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      updatedAtUtc: DateTime.parse(json['updatedAtUtc'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'make': make,
      'model': model,
      'year': year,
      'notes': notes,
    };
  }
}
