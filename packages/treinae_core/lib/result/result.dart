/// Representa o resultado de uma operação.
sealed class Result<T> {
  const Result();
}

/// A operação deu certo e retornou um valor.
final class Ok<T> extends Result<T> {
  const Ok(this.value);

  final T value;
}

/// A operação falhou e retornou um erro.
final class Failure<T> extends Result<T> {
  const Failure(this.error);

  final AppError error;
}

/// Informações de um erro para o aplicativo.
class AppError {
  const AppError({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;
}