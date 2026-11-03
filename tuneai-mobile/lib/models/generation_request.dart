class GenerationRequest {
  final String id;
  final String carProjectId;
  final String userId;
  final String prompt;
  final String style;
  final String? targetParts;
  final String resolution;
  final String requestMode;
  final String status;
  final String openAiModel;
  final String? errorCode;
  final String? errorMessage;
  final int creditsCost;
  final DateTime createdAtUtc;
  final DateTime? completedAtUtc;
  final List<String> generatedImageIds;
  final List<String> favoriteImageIds;

  GenerationRequest({
    required this.id,
    required this.carProjectId,
    required this.userId,
    required this.prompt,
    required this.style,
    this.targetParts,
    required this.resolution,
    this.requestMode = 'ImageToImageEdit',
    required this.status,
    required this.openAiModel,
    this.errorCode,
    this.errorMessage,
    required this.creditsCost,
    required this.createdAtUtc,
    this.completedAtUtc,
    this.generatedImageIds = const [],
    this.favoriteImageIds = const [],
  });

  factory GenerationRequest.fromJson(Map<String, dynamic> json) {
    return GenerationRequest(
      id: json['id'] as String,
      carProjectId: json['carProjectId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      style: json['style'] as String? ?? '',
      targetParts: json['targetParts'] as String?,
      resolution: json['resolution'] as String? ?? '1024x1024',
      requestMode: json['requestMode'] as String? ?? 'ImageToImageEdit',
      status: json['status'] as String? ?? 'Pending',
      openAiModel: json['openAiModel'] as String? ?? 'gpt-image-2.5-sunburst',
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
      creditsCost: json['creditsCost'] as int? ?? 1,
      createdAtUtc: DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ?? DateTime.now(),
      completedAtUtc: json['completedAtUtc'] != null
          ? DateTime.tryParse(json['completedAtUtc'] as String)
          : null,
      generatedImageIds: (json['generatedImageIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      favoriteImageIds: (json['favoriteImageIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  bool isImageFavorite(String imageId) => favoriteImageIds.contains(imageId);

  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isFailed => status.toLowerCase() == 'failed';
  bool get isProcessing => status.toLowerCase() == 'processing' || status.toLowerCase() == 'pending';
}
