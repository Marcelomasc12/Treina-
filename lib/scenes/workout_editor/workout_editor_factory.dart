import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import '../../storage/auth_storage.dart';
import 'workout_editor_coordinator.dart';
import 'workout_editor_server.dart';
import 'workout_editor_view_model.dart';
import 'workout_editor_view.dart';
abstract final class WorkoutEditorFactory {
  static Widget make({String? workoutId}) => _EditorScene(workoutId: workoutId);
}
class _EditorScene extends StatefulWidget {
  const _EditorScene({this.workoutId});
  final String? workoutId;
  @override
  State<_EditorScene> createState() => _EditorSceneState();
}
class _EditorSceneState extends State<_EditorScene> {
  late final vm = WorkoutEditorViewModel(workoutId: widget.workoutId,
    server: DefaultWorkoutEditorServer(client: ApiClient(baseUrl:
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:8080' : 'http://127.0.0.1:8080'),
      storage: const AuthStorage()), coordinator: const DefaultWorkoutEditorCoordinator());
  @override
  Widget build(BuildContext context) => WorkoutEditorView(viewModel: vm);
}
