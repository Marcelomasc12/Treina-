import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';
import '../../storage/auth_storage.dart';
import 'profile_coordinator.dart';
import 'profile_server.dart';
import 'profile_view.dart';
import 'profile_view_model.dart';

abstract final class ProfileFactory {
  static Widget make({required ValueNotifier<ThemeMode> themeNotifier}) =>
      _ProfileScene(themeNotifier: themeNotifier);
}

class _ProfileScene extends StatefulWidget {
  const _ProfileScene({required this.themeNotifier});
  final ValueNotifier<ThemeMode> themeNotifier;
  @override
  State<_ProfileScene> createState() => _ProfileSceneState();
}

class _ProfileSceneState extends State<_ProfileScene> {
  late final Widget _view = _make();
  Widget _make() {
    final baseUrl = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080' : 'http://127.0.0.1:8080';
    return ProfileView(viewModel: ProfileViewModel(
      server: DefaultProfileServer(client: ApiClient(baseUrl: baseUrl),
        storage: const AuthStorage()),
      coordinator: const DefaultProfileCoordinator(),
      themeNotifier: widget.themeNotifier,
    ));
  }
  @override
  Widget build(BuildContext context) => _view;
}
