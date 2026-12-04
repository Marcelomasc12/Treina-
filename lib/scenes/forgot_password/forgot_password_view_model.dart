import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';

import 'forgot_password_coordinator.dart';
import 'forgot_password_server.dart';

enum ForgotPasswordStep { email, reset, success }

class ForgotPasswordViewModel extends ChangeNotifier {
  ForgotPasswordViewModel({
    required this.server,
    required this.coordinator,
  });

  final ForgotPasswordServer server;
  final ForgotPasswordCoordinator coordinator;

  final emailController = TextEditingController();
  final tokenController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  ForgotPasswordStep _step = ForgotPasswordStep.email;
  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;

  ForgotPasswordStep get step => _step;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void onFieldChanged(String value) {
    if (_isDisposed || _errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> requestRecovery() async {
    if (_isLoading || _isDisposed) return;

    final email = emailController.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showError('Digite um e-mail válido.');
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await server.requestRecovery(email: email);
      if (_isDisposed) return;

      switch (result) {
        case Ok():
          _step = ForgotPasswordStep.reset;
        case Failure(error: final error):
          _errorMessage = error.message;
      }
    } catch (_) {
      if (!_isDisposed) {
        _errorMessage = 'Não foi possível solicitar a recuperação. '
            'Tente novamente.';
      }
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> resetPassword() async {
    if (_isLoading || _isDisposed) return;

    final token = tokenController.text.trim();
    final password = passwordController.text;
    final confirmation = confirmPasswordController.text;

    if (token.isEmpty) {
      _showError('Informe o código de recuperação.');
      return;
    }
    if (password.isEmpty) {
      _showError('Informe a nova senha.');
      return;
    }
    if (password != confirmation) {
      _showError('As senhas não coincidem.');
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await server.resetPassword(
        token: token,
        newPassword: password,
      );
      if (_isDisposed) return;

      switch (result) {
        case Ok():
          passwordController.clear();
          confirmPasswordController.clear();
          tokenController.clear();
          _step = ForgotPasswordStep.success;
        case Failure(error: final error):
          _errorMessage = error.message;
      }
    } catch (_) {
      if (!_isDisposed) {
        _errorMessage = 'Não foi possível alterar a senha. Tente novamente.';
      }
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  void restart() {
    if (_isLoading || _isDisposed) return;
    _step = ForgotPasswordStep.email;
    _errorMessage = null;
    tokenController.clear();
    passwordController.clear();
    confirmPasswordController.clear();
    notifyListeners();
  }

  void navigateToLogin(BuildContext context) {
    if (_isLoading || _isDisposed || !context.mounted) return;
    coordinator.navigateToLogin(context);
  }

  void _showError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    emailController.dispose();
    tokenController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    server.dispose();
    super.dispose();
  }
}
