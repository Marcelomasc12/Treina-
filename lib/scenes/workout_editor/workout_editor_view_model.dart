import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import 'package:treinae_core/models/training.dart';
import 'workout_editor_server.dart';
import 'workout_editor_coordinator.dart';
class WorkoutEditorViewModel extends ChangeNotifier {
  WorkoutEditorViewModel({required this.server, required this.coordinator, this.workoutId});
  final WorkoutEditorServer server;
  final WorkoutEditorCoordinator coordinator;
  final String? workoutId;
  final name = TextEditingController();
  final description = TextEditingController();
  final List<WorkoutExercise> exercises = [];
  bool loading = false;
  bool saving = false;
  bool loaded = false;
  bool dirty = false;
  bool _disposed = false;
  String? errorMessage;
  bool expired = false;
  void changed(String value) { dirty = true; }
  void _error(AppError e) {
    errorMessage = e.message; expired = e.code == 'unauthorized' || e.code == 'token_expired';
  }
  Future<void> load() async {
    if (_disposed || loading) { return; }
    if (workoutId == null) { loaded = true; notifyListeners(); return; }
    loading = true; errorMessage = null; notifyListeners();
    final result = await server.fetch(workoutId!);
    if (_disposed) { return; }
    switch (result) {
      case Ok(value: final workout):
        name.text = workout.name; description.text = workout.description ?? '';
        exercises.clear(); exercises.addAll(workout.exercises); loaded = true; dirty = false;
      case Failure(error: final e): _error(e);
    }
    loading = false; notifyListeners();
  }
  Future<List<Map<String, dynamic>>> suggestions(String query) async {
    final result = await server.suggestions(query);
    return switch (result) {
      Ok(value: final items) => items,
      Failure(error: final error) => throw Exception(error.message),
    };
  }
  void setExercise(WorkoutExercise value, {int? index}) {
    if (index == null) { exercises.add(value); } else { exercises[index] = value; }
    dirty = true; errorMessage = null; notifyListeners();
  }
  void remove(int index) { exercises.removeAt(index); dirty = true; notifyListeners(); }
  void move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= exercises.length) { return; }
    final value = exercises.removeAt(index); exercises.insert(target, value);
    dirty = true; notifyListeners();
  }
  Future<void> save(BuildContext context) async {
    if (saving || !loaded || _disposed) { return; }
    if (name.text.trim().length < 2 || name.text.trim().length > 100) {
      errorMessage = 'Informe um nome de 2 a 100 caracteres.';
    } else if (description.text.trim().length > 300) {
      errorMessage = 'A descrição pode ter até 300 caracteres.';
    } else if (exercises.isEmpty || exercises.length > 30) {
      errorMessage = 'Adicione de 1 a 30 exercícios.';
    } else { errorMessage = null; }
    if (errorMessage != null) { notifyListeners(); return; }
    saving = true; notifyListeners();
    final result = await server.save(id: workoutId, name: name.text,
      description: description.text, exercises: List.of(exercises));
    if (_disposed) { return; }
    saving = false;
    switch (result) {
      case Ok():
        dirty = false; notifyListeners();
        if (context.mounted) { coordinator.close(context); }
      case Failure(error: final e): _error(e); notifyListeners();
    }
  }
  @override
  void dispose() { _disposed = true; name.dispose(); description.dispose(); server.dispose(); super.dispose(); }
}
