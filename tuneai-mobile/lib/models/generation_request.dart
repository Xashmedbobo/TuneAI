class GenerationRequest {
  final String id;
  final String carProjectId;
  final String userId;
  final String prompt;
  final String style;
  final String? targetParts;
  final String resolution;
  final String status;
  final String openAiModel;
  final String? errorCode;
  final String? errorMessage;
  final int creditsCost;
  final DateTime createdAtUtc;
  final DateTime? completedAtUtc;
  final List<String> generatedImageIds;

  GenerationRequest({
    required this.id,
    required this.carProjectId,
    required this.userId,
    required this.prompt,
    required this.style,
    this.targetParts,
    required this.resolution,
    required this.status,
    required this.openAiModel,
    this.errorCode,
    this.errorMessage,
    required this.creditsCost,
    required this.createdAtUtc,
    this.completedAtUtc,
    this.generatedImageIds = const [],
  });

  factory GenerationRequest.fromJson(Map<String, dynamic> json) {
    return GenerationRequest(
      id: json['id'] as String,
      carProjectId: json['carProjectId'] as String,
      userId: json['userId'] as String,
      prompt: json['prompt'] as String,
      style: json['style'] as String,
      targetParts: json['targetParts'] as String?,
      resolution: json['resolution'] as String? ?? '1024x1024',
      status: json['status'] as String? ?? 'Pending',
      openAiModel: json['openAiModel'] as String? ?? 'dall-e-3',
      errorCode: json['errorCode'] as String?,
      errorMessage: json['errorMessage'] as String?,
      creditsCost: json['creditsCost'] as int? ?? 1,
      createdAtUtc: DateTime.parse(json['createdAtUtc'] as String),
      completedAtUtc: json['completedAtUtc'] != null
          ? DateTime.parse(json['completedAtUtc'] as String)
          : null,
      generatedImageIds: (json['generatedImageIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }
}
