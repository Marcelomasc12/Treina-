import '../models/session.dart';

abstract interface class SessionStorage {
  /// Recupera a sessão salva.
  /// Retorna null quando não existe uma sessão.
  Future<Session?> read();

  /// Salva a sessão do usuário.
  Future<void> write(Session session);

  /// Apaga a sessão salva.
  Future<void> clear();
}