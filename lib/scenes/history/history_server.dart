import 'package:treinae_core/treinae_core.dart';

class HistoryData {
  const HistoryData({required this.sessions, required this.workouts});
  final List<Map<String, dynamic>> sessions;
  final List<Map<String, dynamic>> workouts;
}

abstract interface class HistoryServer {
  Future<Result<HistoryData>> load();
  Future<Result<Map<String, dynamic>>> detail(String id);
  void dispose();
}

class DefaultHistoryServer implements HistoryServer {
  const DefaultHistoryServer({required this.client, required this.storage});
  final ApiClient client;
  final SessionStorage storage;

  Future<void> _authenticate() async {
    final session = await storage.read();
    if (session == null || session.isExpired) {
      throw const AppError(code: 'unauthorized', message: 'Entre novamente para consultar seu histórico.');
    }
    client.token = session.token;
  }

  Future<List<Map<String, dynamic>>> _pages(String path) async {
    final items = <Map<String, dynamic>>[];
    for (int page = 1; ; page++) {
      final separator = path.contains('?') ? '&' : '?';
      final result = await client.get('$path${separator}page=$page&pageSize=100');
      switch (result) {
        case Failure(error: final error):
          throw error;
        case Ok(value: final value):
          final data = value as Map<String, dynamic>;
          final batch = (data['items'] as List)
              .map((item) => Map<String, dynamic>.from(item as Map)).toList();
          items.addAll(batch);
          if (batch.isEmpty || items.length >= (data['total'] as num).toInt()) {
            return items;
          }
      }
    }
  }

  @override
  Future<Result<HistoryData>> load() async {
    try {
      await _authenticate();
      final sessions = await _pages('/sessions?status=completed');
      final workouts = await _pages('/workouts');
      return Ok(HistoryData(sessions: sessions, workouts: workouts));
    } on AppError catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(AppError(code: 'history_error', message: 'Não foi possível carregar o histórico. Tente novamente.'));
    }
  }

  @override
  Future<Result<Map<String, dynamic>>> detail(String id) async {
    try {
      await _authenticate();
      final result = await client.get('/sessions/${Uri.encodeComponent(id)}');
      return switch (result) {
        Ok(value: final value) => Ok(Map<String, dynamic>.from(value as Map)),
        Failure(error: final error) => Failure(error),
      };
    } on AppError catch (error) {
      return Failure(error);
    } catch (_) {
      return const Failure(AppError(code: 'detail_error', message: 'Não foi possível abrir os detalhes do treino.'));
    }
  }

  @override
  void dispose() => client.close();
}
