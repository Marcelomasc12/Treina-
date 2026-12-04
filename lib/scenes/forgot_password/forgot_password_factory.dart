import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';

import 'forgot_password_coordinator.dart';
import 'forgot_password_server.dart';
import 'forgot_password_view.dart';
import 'forgot_password_view_model.dart';

abstract final class ForgotPasswordFactory {
  static Widget make() {
    final baseUrl =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
            ? 'http://10.0.2.2:8080'
            : 'http://127.0.0.1:8080';

    final server = DefaultForgotPasswordServer(
      client: ApiClient(baseUrl: baseUrl),
    );

    final viewModel = ForgotPasswordViewModel(
      server: server,
      coordinator: const DefaultForgotPasswordCoordinator(),
    );

    return ForgotPasswordView(viewModel: viewModel);
  }
}
