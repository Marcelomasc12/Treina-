import 'package:flutter/material.dart';

abstract interface class ForgotPasswordCoordinator {
  void navigateToLogin(BuildContext context);
}

class DefaultForgotPasswordCoordinator implements ForgotPasswordCoordinator {
  const DefaultForgotPasswordCoordinator();

  @override
  void navigateToLogin(BuildContext context) {
    final navigator = Navigator.of(context);

    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushNamedAndRemoveUntil('/', (route) => false);
    }
  }
}
