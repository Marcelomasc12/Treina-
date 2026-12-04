import 'package:treinae_core/treinae_core.dart';

abstract interface class ForgotPasswordServer {
  Future<Result<void>> requestRecovery({required String email});

  Future<Result<void>> resetPassword({
    required String token,
    required String newPassword,
  });

  void dispose();
}

class DefaultForgotPasswordServer implements ForgotPasswordServer {
  const DefaultForgotPasswordServer({required this.client});

  final ApiClient client;

  @override
  Future<Result<void>> requestRecovery({required String email}) async {
    final result = await client.post(
      '/auth/forgot-password',
      body: {'email': email.trim()},
    );

    return switch (result) {
      Ok() => const Ok<void>(null),
      Failure(error: final error) => Failure<void>(error),
    };
  }

  @override
  Future<Result<void>> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    final result = await client.post(
      '/auth/reset-password',
      body: {'token': token.trim(), 'newPassword': newPassword},
    );

    return switch (result) {
      Ok() => const Ok<void>(null),
      Failure(error: final error) => Failure<void>(error),
    };
  }

  @override
  void dispose() {
    client.close();
  }
}
