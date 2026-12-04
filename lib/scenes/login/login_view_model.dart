import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';

import 'login_coordinator.dart';
import 'server_login.dart';

class LoginViewModel extends ChangeNotifier {
  LoginViewModel({
    required this.server,
    required this.coordinator,
  });

  final ServerLogin server;
  final LoginCoordinator coordinator;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void onEmailChanged(String value) {
    _clearError();
  }

  void onPasswordChanged(String value) {
    _clearError();
  }

  void _clearError() {
    if (_isDisposed || _errorMessage == null) return;

    _errorMessage = null;
    notifyListeners();
  }

  Future<void> submit(BuildContext context) async {
    if (_isLoading || _isDisposed) return;

    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _errorMessage = 'Preencha o e-mail e a senha.';
      notifyListeners();
      return;
    }

    final emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

    if (!emailPattern.hasMatch(email)) {
      _errorMessage = 'Digite um e-mail válido.';
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    bool loginSucceeded = false;

    try {
      final result = await server.fetchLogin(
        email: email,
        password: password,
      );

      if (_isDisposed) return;

      switch (result) {
        case Ok():
          loginSucceeded = true;

        case Failure(error: final error):
          _errorMessage = error.message;
      }
    } catch (_) {
      if (!_isDisposed) {
        _errorMessage = 'Não foi possível entrar. Tente novamente.';
      }
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }

    if (_isDisposed || !context.mounted) return;

    if (loginSucceeded) {
      passwordController.clear();
      coordinator.navigateToHome(context);
    }
  }

  void navigateToForgotPassword(BuildContext context) {
    if (_isDisposed || _isLoading || !context.mounted) return;

    coordinator.navigateToForgotPassword(context);
  }

  void navigateToRegister(BuildContext context) {
    if (_isDisposed || _isLoading || !context.mounted) return;

    coordinator.navigateToRegister(context);
  }

  @override
  void dispose() {
    _isDisposed = true;

    emailController.dispose();
    passwordController.dispose();

    super.dispose();
  }
}