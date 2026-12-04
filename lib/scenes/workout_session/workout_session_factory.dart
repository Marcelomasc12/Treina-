import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import '../../storage/auth_storage.dart';
import 'workout_session_coordinator.dart';
import 'workout_session_server.dart';
import 'workout_session_view_model.dart';
import 'workout_session_view.dart';
abstract final class WorkoutSessionFactory {
  static Widget make({required String workoutId}) => _SessionScene(workoutId: workoutId);
}
class _SessionScene extends StatefulWidget {
  const _SessionScene({required this.workoutId});
  final String workoutId;
  @override
  State<_SessionScene> createState() => _SessionSceneState();
}
class _SessionSceneState extends State<_SessionScene> {
  late final vm = WorkoutSessionViewModel(workoutId: widget.workoutId,
    server: DefaultWorkoutSessionServer(client: ApiClient(baseUrl:
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:8080' : 'http://127.0.0.1:8080'),
      storage: const AuthStorage()), coordinator: const DefaultWorkoutSessionCoordinator());
  @override
  Widget build(BuildContext context) => WorkoutSessionView(viewModel: vm);
}
