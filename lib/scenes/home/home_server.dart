import 'package:treinae_core/treinae_core.dart';

class HomeData {
  const HomeData({required this.user, required this.summary,
    required this.suggestedWorkout});
  final User user;
  final Map<String, dynamic> summary;
  final Map<String, dynamic>? suggestedWorkout;
}

abstract interface class HomeServer {
  Future<Result<HomeData>> fetchHome(String month);
  void dispose();
}

class DefaultHomeServer implements HomeServer {
  const DefaultHomeServer({required this.client, required this.storage});
  final ApiClient client;
  final SessionStorage storage;

  @override
  Future<Result<HomeData>> fetchHome(String month) async {
    try {
      final session = await storage.read();
      if (session == null || session.isExpired) {
        return const Failure<HomeData>(AppError(
          code: 'unauthorized', message: 'Sua sessão expirou. Entre novamente.'));
      }
      client.token = session.token;
      final results = await Future.wait([
        client.get('/me'),
        client.get('/summary?month=$month'),
        client.get('/workouts?page=1&pageSize=1'),
      ]);
      for (final result in results) {
        if (result case Failure(error: final error)) {
          return Failure<HomeData>(error);
        }
      }
      final userJson = (results[0] as Ok<Object?>).value
          as Map<String, dynamic>;
      final summary = (results[1] as Ok<Object?>).value
          as Map<String, dynamic>;
      final page = (results[2] as Ok<Object?>).value
          as Map<String, dynamic>;
      final items = page['items'] as List<dynamic>;
      final user = User.fromJson(userJson);
      return Ok(HomeData(
        user: user,
        summary: summary,
        suggestedWorkout: items.isEmpty ? null
            : Map<String, dynamic>.from(items.first as Map),
      ));
    } catch (_) {
      return const Failure<HomeData>(AppError(
        code: 'load_error', message: 'Não foi possível carregar o início. '
            'Verifique a conexão e tente novamente.'));
    }
  }

  @override
  void dispose() => client.close();
}
