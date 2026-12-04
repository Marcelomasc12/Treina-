class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.avatarUrl,
    required this.monthlyGoal,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final int monthlyGoal;
  final DateTime createdAt;

  /// Converte os dados JSON da API em um objeto User.
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      monthlyGoal: json['monthlyGoal'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// Converte o usuário em JSON para armazenamento local.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'avatarUrl': avatarUrl,
      'monthlyGoal': monthlyGoal,
      'createdAt': createdAt.toUtc().toIso8601String(),
    };
  }
}