import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';

import '../../storage/auth_storage.dart';
import 'register_coordinator.dart';
import 'register_server.dart';
import 'register_view.dart';
import 'register_view_model.dart';

abstract final class RegisterFactory {
  static Widget make() {
    final baseUrl =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? 'http://10.0.2.2:8080'
            : 'http://127.0.0.1:8080';

    final server = DefaultRegisterServer(
      client: ApiClient(baseUrl: baseUrl),
      storage: const AuthStorage(),
    );

    final viewModel = RegisterViewModel(
      server: server,
      coordinator: const DefaultRegisterCoordinator(),
    );

    return RegisterView(viewModel: viewModel);
  }
}
