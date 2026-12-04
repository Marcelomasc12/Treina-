import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import '../../storage/auth_storage.dart';
import 'workouts_coordinator.dart';
import 'workouts_server.dart';
import 'workouts_view.dart';
import 'workouts_view_model.dart';

abstract final class WorkoutsFactory {
  static Widget make() => const _WorkoutsScene();
}
class _WorkoutsScene extends StatefulWidget {
  const _WorkoutsScene();
  @override
  State<_WorkoutsScene> createState() => _WorkoutsSceneState();
}
class _WorkoutsSceneState extends State<_WorkoutsScene> {
  late final viewModel = WorkoutsViewModel(
    server: DefaultWorkoutsServer(client: ApiClient(baseUrl:
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080' : 'http://127.0.0.1:8080'), storage: const AuthStorage()),
    coordinator: const DefaultWorkoutsCoordinator());
  @override
  Widget build(BuildContext context) => WorkoutsView(viewModel: viewModel);
}
