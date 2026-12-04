import 'package:flutter/material.dart';

abstract interface class RegisterCoordinator {
  void navigateToHome(BuildContext context);
  void navigateToLogin(BuildContext context);
}

class DefaultRegisterCoordinator implements RegisterCoordinator {
  const DefaultRegisterCoordinator();

  @override
  void navigateToHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
  }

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
