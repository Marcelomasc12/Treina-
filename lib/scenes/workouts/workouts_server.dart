import 'package:treinae_core/treinae_core.dart';

abstract interface class WorkoutsServer {
  Future<Result<List<Map<String, dynamic>>>> list(String path);
  Future<Result<Map<String, dynamic>>> detail(String path);
  Future<Result<void>> remove(String id);
  void dispose();
}

class DefaultWorkoutsServer implements WorkoutsServer {
  const DefaultWorkoutsServer({required this.client, required this.storage});
  final ApiClient client;
  final SessionStorage storage;
  Future<void> _auth() async {
    final session = await storage.read();
    if (session == null || session.isExpired) {
      throw const AppError(code: 'unauthorized', message: 'Entre novamente para continuar.');
    }
    client.token = session.token;
  }
  @override
  Future<Result<List<Map<String, dynamic>>>> list(String path) async {
    try {
      await _auth();
      final items = <Map<String, dynamic>>[];
      int page = 1;
      while (true) {
        final separator = path.contains('?') ? '&' : '?';
        final result = await client.get('$path${separator}page=$page&pageSize=100');
        switch (result) {
          case Failure(error: final error): return Failure(error);
          case Ok(value: final value):
            final data = value as Map<String, dynamic>;
            final batch = (data['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
            items.addAll(batch);
            if (batch.isEmpty || items.length >= (data['total'] as int)) {
              return Ok(items);
            }
            page++;
        }
      }
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'load_error', message: 'Não foi possível carregar os treinos.')); }
  }
  @override
  Future<Result<Map<String, dynamic>>> detail(String path) async {
    try {
      await _auth();
      final result = await client.get(path);
      return switch (result) {
        Ok(value: final value) => Ok(value as Map<String, dynamic>),
        Failure(error: final error) => Failure(error),
      };
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'load_error', message: 'Não foi possível abrir a ficha.')); }
  }
  @override
  Future<Result<void>> remove(String id) async {
    try {
      await _auth();
      final result = await client.delete('/workouts/${Uri.encodeComponent(id)}');
      return switch (result) { Ok() => const Ok<void>(null), Failure(error: final e) => Failure<void>(e) };
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'delete_error', message: 'Não foi possível excluir a ficha.')); }
  }
  @override
  void dispose() => client.close();
}
