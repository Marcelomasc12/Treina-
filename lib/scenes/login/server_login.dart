import 'package:treinae_core/treinae_core.dart';

abstract interface class ServerLogin {
  Future<Result<Session>> fetchLogin({
    required String email,
    required String password,
  });
}

class LoginServer implements ServerLogin {
  const LoginServer({
    required this.authRepository,
  });

  final AuthRepository authRepository;

  @override
  Future<Result<Session>> fetchLogin({
    required String email,
    required String password,
  }) {
    return authRepository.login(
      email: email,
      password: password,
    );
  }
}