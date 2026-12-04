import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import '../../storage/auth_storage.dart';
import 'home_coordinator.dart';
import 'home_server.dart';
import 'home_view.dart';
import 'home_view_model.dart';

abstract final class HomeFactory {
  static Widget make() => const _HomeScene();
}

class _HomeScene extends StatefulWidget {
  const _HomeScene();
  @override
  State<_HomeScene> createState() => _HomeSceneState();
}

class _HomeSceneState extends State<_HomeScene> {
  late final Widget _view = _make();
  Widget _make() {
    final baseUrl = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080' : 'http://127.0.0.1:8080';
    return HomeView(viewModel: HomeViewModel(
      server: DefaultHomeServer(client: ApiClient(baseUrl: baseUrl),
        storage: const AuthStorage()),
      coordinator: const DefaultHomeCoordinator(),
    ));
  }
  @override
  Widget build(BuildContext context) => _view;
}
