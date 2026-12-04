import 'user.dart';

class Session {
  const Session({
    required this.token,
    required this.user,
    required this.expiresAt,
  });

  final String token;
  final User user;
  final DateTime expiresAt;

  /// Cabeçalho usado nas requisições autenticadas.
  String get authorizationHeader => 'Bearer $token';

  /// Indica se o prazo de validade do token já terminou.
  bool get isExpired {
    return !DateTime.now().toUtc().isBefore(expiresAt.toUtc());
  }

  /// Cria a sessão a partir da resposta de login ou cadastro.
  factory Session.fromResponse(Map<String, dynamic> json) {
    final expiresIn = json['expiresIn'] as int;

    return Session(
      token: json['token'] as String,
      user: User.fromJson(
        json['user'] as Map<String, dynamic>,
      ),
      expiresAt: DateTime.now().toUtc().add(
        Duration(seconds: expiresIn),
      ),
    );
  }

  /// Recupera uma sessão anteriormente salva no dispositivo.
  factory Session.fromJson(Map<String, dynamic> json) {
    return Session(
      token: json['token'] as String,
      user: User.fromJson(
        json['user'] as Map<String, dynamic>,
      ),
      expiresAt: DateTime.parse(
        json['expiresAt'] as String,
      ).toUtc(),
    );
  }

  /// Prepara a sessão para ser salva no dispositivo.
  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'user': user.toJson(),
      'expiresAt': expiresAt.toUtc().toIso8601String(),
    };
  }
}