import '../models/session.dart';
import '../network/api_client.dart';
import '../result/result.dart';
import '../storage/session_storage.dart';
import 'auth_repository.dart';

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository({
    required ApiClient client,
    required SessionStorage storage,
  })  : _client = client,
        _storage = storage;

  final ApiClient _client;
  final SessionStorage _storage;

  Session? _currentSession;

  @override
  Session? get currentSession => _currentSession;

  @override
  Future<Result<Session>> login({
    required String email,
    required String password,
  }) async {
    final result = await _client.post(
      '/auth/login',
      body: {
        'email': email.trim(),
        'password': password,
      },
    );

    switch (result) {
      case Failure(error: final error):
        return Failure<Session>(error);

      case Ok(value: final data):
        final Session session;

        try {
          if (data is! Map<String, dynamic>) {
            throw const FormatException('Resposta de login inválida.');
          }

          session = Session.fromResponse(data);

          if (session.token.isEmpty || session.isExpired) {
            throw const FormatException('Sessão inválida.');
          }
        } catch (_) {
          return const Failure<Session>(
            AppError(
              code: 'invalid_session',
              message: 'O servidor retornou dados de sessão inválidos.',
            ),
          );
        }

        try {
          await _storage.write(session);
        } catch (_) {
          return const Failure<Session>(
            AppError(
              code: 'storage_error',
              message: 'Não foi possível salvar a sessão. Tente novamente.',
            ),
          );
        }

        _currentSession = session;
        _client.token = session.token;

        return Ok<Session>(session);
    }
  }

  @override
  Future<void> restore() async {
    // Limpa o estado em memória antes de recuperar a sessão.
    _currentSession = null;
    _client.token = null;

    final session = await _storage.read();

    if (session == null) {
      return;
    }

    if (session.isExpired) {
      await _storage.clear();
      return;
    }

    _currentSession = session;
    _client.token = session.token;
  }

  @override
  Future<Result<void>> logout() async {
    // Tenta invalidar o token no mock antes de apagá-lo do app.
    final result = await _client.post('/auth/logout');

    _currentSession = null;
    _client.token = null;

    try {
      await _storage.clear();
    } catch (_) {
      return const Failure<void>(
        AppError(
          code: 'storage_error',
          message: 'Não foi possível apagar a sessão salva. '
              'Tente sair novamente.',
        ),
      );
    }

    switch (result) {
      case Ok():
        return const Ok<void>(null);

      case Failure(error: final error):
        return Failure<void>(
          AppError(
            code: error.code,
            message: 'A sessão foi removida deste dispositivo, '
                'mas o servidor não confirmou o encerramento.',
          ),
        );
    }
  }
}