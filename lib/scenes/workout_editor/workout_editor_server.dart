import 'package:treinae_core/treinae_core.dart';
import 'package:treinae_core/models/training.dart';

abstract interface class WorkoutEditorServer {
  Future<Result<Workout>> fetch(String id);
  Future<Result<Workout>> save({String? id, required String name,
    required String description, required List<WorkoutExercise> exercises});
  Future<Result<List<Map<String, dynamic>>>> suggestions(String query);
  void dispose();
}
class DefaultWorkoutEditorServer implements WorkoutEditorServer {
  const DefaultWorkoutEditorServer({required this.client, required this.storage});
  final ApiClient client;
  final SessionStorage storage;
  Future<void> _auth() async {
    final session = await storage.read();
    if (session == null || session.isExpired) {
      throw const AppError(code: 'unauthorized', message: 'Sua sessão expirou. Entre novamente.');
    }
    client.token = session.token;
  }
  Result<Workout> _parse(Result<Object?> result) => switch (result) {
    Ok(value: final data) => Ok(Workout.fromJson(data as Map<String, dynamic>)),
    Failure(error: final error) => Failure(error),
  };
  @override
  Future<Result<Workout>> fetch(String id) async {
    try { await _auth(); return _parse(await client.get('/workouts/${Uri.encodeComponent(id)}')); }
    on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'load_error', message: 'Não foi possível abrir o treino.')); }
  }
  @override
  Future<Result<Workout>> save({String? id, required String name,
    required String description, required List<WorkoutExercise> exercises}) async {
    try {
      await _auth();
      final body = <String, dynamic>{'name': name.trim(),
        'description': description.trim().isEmpty ? null : description.trim(),
        'exercises': exercises.map((e) => e.toJson()).toList()};
      return _parse(id == null ? await client.post('/workouts', body: body)
        : await client.put('/workouts/${Uri.encodeComponent(id)}', body: body));
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'save_error', message: 'Não foi possível confirmar o salvamento. Confira a lista antes de tentar criar outra ficha.')); }
  }
  @override
  Future<Result<List<Map<String, dynamic>>>> suggestions(String query) async {
    try {
      await _auth();
      final result = await client.get('/exercises?q=${Uri.encodeQueryComponent(query)}&page=1&pageSize=100');
      return switch (result) {
        Ok(value: final data) => Ok(((data as Map<String, dynamic>)['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map)).toList()),
        Failure(error: final error) => Failure(error),
      };
    } on AppError catch (e) { return Failure(e); }
    catch (_) { return const Failure(AppError(code: 'catalog_error', message: 'Não foi possível buscar sugestões. Você pode digitar um nome próprio.')); }
  }
  @override
  void dispose() => client.close();
}
