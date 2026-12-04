import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import '../../storage/auth_storage.dart';
import 'history_coordinator.dart';
import 'history_server.dart';
import 'history_view.dart';
import 'history_view_model.dart';

abstract final class HistoryFactory {
  static Widget make() => const _HistoryScene();
}

class _HistoryScene extends StatefulWidget {
  const _HistoryScene();
  @override
  State<_HistoryScene> createState() => _HistorySceneState();
}

class _HistorySceneState extends State<_HistoryScene> {
  late final viewModel = HistoryViewModel(
    server: DefaultHistoryServer(
      client: ApiClient(baseUrl: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:8080' : 'http://127.0.0.1:8080'),
      storage: const AuthStorage(),
    ),
    coordinator: const DefaultHistoryCoordinator(),
  );

  @override
  Widget build(BuildContext context) => HistoryView(viewModel: viewModel);
}
