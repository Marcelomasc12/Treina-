import 'package:treinae_core/treinae_core.dart';

abstract interface class ProfileServer {
  Future<Result<User>> fetchProfile();
  Future<Result<User>> updateProfile({required String name,
    required String? avatarUrl, required int monthlyGoal});
  Future<Result<void>> changePassword({required String currentPassword,
    required String newPassword});
  Future<Result<void>> logout();
  void dispose();
}

class DefaultProfileServer implements ProfileServer {
  const DefaultProfileServer({required this.client, required this.storage});
  final ApiClient client;
  final SessionStorage storage;

  Future<Result<Object?>> _call(String path, {
    Map<String, dynamic>? body, bool update = false,
  }) async {
    try {
      final session = await storage.read();
      if (session == null || session.isExpired) {
        return const Failure<Object?>(AppError(code: 'unauthorized',
          message: 'Sua sessão expirou. Entre novamente.'));
      }
      client.token = session.token;
      return update ? await client.put(path, body: body) : await client.get(path);
    } catch (_) {
      return const Failure<Object?>(AppError(code: 'profile_error',
        message: 'Não foi possível concluir a solicitação. Tente novamente.'));
    }
  }

  @override
  Future<Result<User>> fetchProfile() async {
    final result = await _call('/me');
    switch (result) {
      case Failure(error: final error): return Failure<User>(error);
      case Ok(value: final data):
        try {
          return Ok(User.fromJson(data as Map<String, dynamic>));
        } catch (_) {
          return const Failure<User>(AppError(code: 'invalid_response',
            message: 'O servidor retornou um perfil inválido.'));
        }
    }
  }

  @override
  Future<Result<User>> updateProfile({required String name,
    required String? avatarUrl, required int monthlyGoal}) async {
    final result = await _call('/me', update: true, body: {
      'name': name.trim(), 'avatarUrl': avatarUrl, 'monthlyGoal': monthlyGoal,
    });
    switch (result) {
      case Failure(error: final error): return Failure<User>(error);
      case Ok(value: final data):
        final User user;
        try {
          user = User.fromJson(data as Map<String, dynamic>);
        } catch (_) {
          return const Failure<User>(AppError(code: 'invalid_response',
            message: 'O servidor retornou um perfil inválido.'));
        }
        try {
          final previous = await storage.read();
          if (previous != null) {
            await storage.write(Session(token: previous.token,
              user: user, expiresAt: previous.expiresAt));
          }
        } catch (_) {
          // O perfil no servidor já foi salvo. A próxima consulta GET /me
          // recuperará os dados, mesmo se o cache local não for atualizado.
        }
        return Ok(user);
    }
  }

  @override
  Future<Result<void>> changePassword({required String currentPassword,
    required String newPassword}) async {
    final result = await _call('/me/password', update: true, body: {
      'currentPassword': currentPassword, 'newPassword': newPassword,
    });
    return switch (result) {
      Ok() => const Ok<void>(null),
      Failure(error: final error) => Failure<void>(error),
    };
  }

  @override
  Future<Result<void>> logout() async {
    try {
      final session = await storage.read();
      client.token = session?.token;
      if (session != null) await client.post('/auth/logout');
      // Mesmo sem conexão, sair remove a sessão deste dispositivo.
      await storage.clear();
      client.token = null;
      return const Ok<void>(null);
    } catch (_) {
      return const Failure<void>(AppError(code: 'storage_error',
        message: 'Não foi possível apagar a sessão salva. Tente sair novamente.'));
    }
  }

  @override
  void dispose() => client.close();
}
