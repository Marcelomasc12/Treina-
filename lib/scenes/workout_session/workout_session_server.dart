import 'package:treinae_core/treinae_core.dart';

class SessionLaunch {
  const SessionLaunch({required this.data, required this.userId, this.last});
  final Map<String, dynamic> data;
  final String userId;
  final Map<String, dynamic>? last;
}
abstract interface class WorkoutSessionServer {
  Future<Result<SessionLaunch>> open(String workoutId);
  Future<Result<Map<String, dynamic>>> get(String id);
  Future<Result<Map<String, dynamic>>> save(String id, Map<String, dynamic> body);
  Future<Result<Map<String, dynamic>>> complete(String id);
  Future<Result<void>> cancel(String id);
  void dispose();
}
class DefaultWorkoutSessionServer implements WorkoutSessionServer {
  const DefaultWorkoutSessionServer({required this.client, required this.storage});
  final ApiClient client;
  final SessionStorage storage;
  Future<Session> _auth() async {
    final auth = await storage.read();
    if (auth == null || auth.isExpired) {
      throw const AppError(code: 'unauthorized', message: 'Sua sessão de acesso expirou. Entre novamente.');
    }
    client.token = auth.token; return auth;
  }
  Future<Result<Map<String, dynamic>>> _request(String method, String path, {Map<String, dynamic>? body}) async {
    try {
      await _auth();
      final result = switch (method) {
        'PUT' => await client.put(path, body: body),
        'POST' => await client.post(path, body: body),
        _ => await client.get(path),
      };
      return switch (result) {
        Ok(value: final data) => Ok(data as Map<String, dynamic>),
        Failure(error: final e) => Failure(e),
      };
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'connection_error', message: 'Não foi possível comunicar com o servidor. Seu rascunho será mantido.')); }
  }
  Future<Map<String, dynamic>?> _active() async {
    final result = await _request('GET', '/sessions?status=in_progress&page=1&pageSize=1');
    switch (result) {
      case Failure(error: final e): throw e;
      case Ok(value: final page):
        final items = page['items'] as List;
        if (items.isEmpty) { return null; }
        final detail = await get((items.first as Map)['id'] as String);
        return switch (detail) { Ok(value: final data) => data, Failure(error: final e) => throw e };
    }
  }
  @override
  Future<Result<SessionLaunch>> open(String workoutId) async {
    try {
      final auth = await _auth();
      Map<String, dynamic>? data = await _active();
      if (data == null) {
        final result = await _request('POST', '/sessions', body: {'workoutId': workoutId});
        switch (result) {
          case Ok(value: final session): data = session;
          case Failure(error: final e):
            // Uma resposta perdida ou outra aba pode já ter iniciado a sessão.
            data = await _active();
            if (data == null) { return Failure(e); }
        }
      }
      final current = data;

      Map<String, dynamic>? last;
      final previous = await _request('GET', '/sessions?status=completed&workoutId='
        '${Uri.encodeQueryComponent(current['workoutId'] as String)}&page=1&pageSize=1');
      if (previous case Ok(value: final page)) {
        final items = page['items'] as List;
        if (items.isNotEmpty) {
          final result = await get((items.first as Map)['id'] as String);
          if (result case Ok(value: final value)) { last = value; }
        }
      }
      return Ok(SessionLaunch(data: current, userId: auth.user.id, last: last));
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'load_error', message: 'Não foi possível iniciar ou retomar o treino. Tente novamente.')); }
  }
  @override
  Future<Result<Map<String, dynamic>>> get(String id) => _request('GET', '/sessions/${Uri.encodeComponent(id)}');
  @override
  Future<Result<Map<String, dynamic>>> save(String id, Map<String, dynamic> body) => _request('PUT', '/sessions/${Uri.encodeComponent(id)}', body: body);
  @override
  Future<Result<Map<String, dynamic>>> complete(String id) => _request('POST', '/sessions/${Uri.encodeComponent(id)}/complete');
  @override
  Future<Result<void>> cancel(String id) async {
    try {
      await _auth(); final result = await client.delete('/sessions/${Uri.encodeComponent(id)}');
      return switch (result) { Ok() => const Ok<void>(null), Failure(error: final e) => Failure<void>(e) };
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'cancel_error', message: 'Não foi possível confirmar o cancelamento. Tente novamente.')); }
  }
  @override
  void dispose() => client.close();
}
