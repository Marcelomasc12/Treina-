import 'package:flutter/material.dart';

abstract interface class ProfileCoordinator {
  void navigateBack(BuildContext context);
  void navigateToLogin(BuildContext context);
}

class DefaultProfileCoordinator implements ProfileCoordinator {
  const DefaultProfileCoordinator();
  @override
  void navigateBack(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed('/home');
    }
  }
  @override
  void navigateToLogin(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
  }
}
