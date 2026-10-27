class UserProfile {
  final String id;
  final String email;
  final String displayName;
  final String role;
  final int availableCredits;
  final DateTime createdAtUtc;

  UserProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.availableCredits,
    required this.createdAtUtc,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: json['displayName'] as String,
      role: json['role'] as String? ?? 'User',
      availableCredits: json['availableCredits'] as int? ?? 0,
      createdAtUtc: DateTime.tryParse(json['createdAtUtc'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'displayName': displayName,
    'role': role,
    'availableCredits': availableCredits,
    'createdAtUtc': createdAtUtc.toIso8601String(),
  };

  UserProfile copyWith({
    String? displayName,
    int? availableCredits,
  }) {
    return UserProfile(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      role: role,
      availableCredits: availableCredits ?? this.availableCredits,
      createdAtUtc: createdAtUtc,
    );
  }
}
