import 'package:treinae_core/treinae_core.dart';

abstract interface class RegisterServer {
  Future<Result<Session>> register({
    required String name,
    required String email,
    required String password,
  });

  void dispose();
}

class DefaultRegisterServer implements RegisterServer {
  const DefaultRegisterServer({
    required this.client,
    required this.storage,
  });

  final ApiClient client;
  final SessionStorage storage;

  @override
  Future<Result<Session>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await client.post(
      '/auth/register',
      body: {
        'name': name.trim(),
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
            throw const FormatException('Resposta de cadastro inválida.');
          }
          session = Session.fromResponse(data);
          if (session.token.isEmpty || session.isExpired) {
            throw const FormatException('Sessão inválida.');
          }
        } catch (_) {
          return const Failure<Session>(
            AppError(
              code: 'invalid_session',
              message: 'O servidor confirmou o cadastro, mas retornou uma '
                  'sessão inválida. Volte ao login e tente entrar.',
            ),
          );
        }

        try {
          await storage.write(session);
        } catch (_) {
          return const Failure<Session>(
            AppError(
              code: 'storage_error',
              message: 'Sua conta foi criada, mas não foi possível salvar '
                  'a sessão. Volte ao login e entre com os dados cadastrados.',
            ),
          );
        }

        client.token = session.token;
        return Ok<Session>(session);
    }
  }

  @override
  void dispose() {
    client.close();
  }
}
