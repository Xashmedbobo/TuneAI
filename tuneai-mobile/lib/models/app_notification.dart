class AppNotification {
  final String id;
  final String title;
  final String message;
  final String type;
  bool isRead;
  final DateTime createdAtUtc;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAtUtc,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      title: json['title'] as String? ?? 'Notice',
      message: json['message'] as String? ?? '',
      type: json['type'] as String? ?? 'SystemNotice',
      isRead: json['isRead'] as bool? ?? false,
      createdAtUtc: DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
