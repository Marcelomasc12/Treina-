import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';

import '../../storage/auth_storage.dart';
import 'login_coordinator.dart';
import 'login_view.dart';
import 'login_view_model.dart';
import 'server_login.dart';

abstract final class LoginFactory {
  static Widget make() {
    final baseUrl =
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080'
        : 'http://127.0.0.1:8080';

    final apiClient = ApiClient(baseUrl: baseUrl);

    const authStorage = AuthStorage();

    final authRepository = RemoteAuthRepository(
      client: apiClient,
      storage: authStorage,
    );

    final server = LoginServer(
      authRepository: authRepository,
    );

    const coordinator = DefaultLoginCoordinator();

    final viewModel = LoginViewModel(
      server: server,
      coordinator: coordinator,
    );

    return LoginView(viewModel: viewModel);
  }
}