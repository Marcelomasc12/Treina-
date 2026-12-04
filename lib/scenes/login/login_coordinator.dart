import 'package:flutter/material.dart';

abstract interface class LoginCoordinator {
  void navigateToHome(BuildContext context);

  void navigateToForgotPassword(BuildContext context);

  void navigateToRegister(BuildContext context);
}

class DefaultLoginCoordinator implements LoginCoordinator {
  const DefaultLoginCoordinator();

  @override
  void navigateToHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/home',
          (route) => false,
    );
  }

  @override
  void navigateToForgotPassword(BuildContext context) {
    Navigator.of(context).pushNamed('/forgot-password');
  }

  @override
  void navigateToRegister(BuildContext context) {
    Navigator.of(context).pushNamed('/register');
  }
}