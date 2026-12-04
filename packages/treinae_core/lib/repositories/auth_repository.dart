import '../models/session.dart';
import '../result/result.dart';

abstract interface class AuthRepository {
  /// Sessão do usuário conectado.
  Session? get currentSession;

  /// Entra com e-mail e senha e salva a sessão recebida.
  Future<Result<Session>> login({
    required String email,
    required String password,
  });

  /// Recupera a sessão salva, verificando a validade local.
  Future<void> restore();

  /// Encerra o acesso e remove a sessão salva.
  Future<Result<void>> logout();
}