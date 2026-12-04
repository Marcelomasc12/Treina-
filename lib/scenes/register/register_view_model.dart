import 'package:flutter/material.dart';
import 'package:treinae_core/treinae_core.dart';

import 'register_coordinator.dart';
import 'register_server.dart';

class RegisterViewModel extends ChangeNotifier {
  RegisterViewModel({required this.server, required this.coordinator});

  final RegisterServer server;
  final RegisterCoordinator coordinator;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _isDisposed = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void onFieldChanged(String value) {
    if (_isDisposed || _errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> submit(BuildContext context) async {
    if (_isLoading || _isDisposed) return;

    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmation = confirmPasswordController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty ||
        confirmation.isEmpty) {
      _showError('Preencha todos os campos.');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showError('Digite um e-mail válido.');
      return;
    }
    if (password != confirmation) {
      _showError('As senhas não coincidem.');
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    bool registered = false;

    try {
      final result = await server.register(
        name: name,
        email: email,
        password: password,
      );
      if (_isDisposed) return;

      switch (result) {
        case Ok():
          registered = true;
          passwordController.clear();
          confirmPasswordController.clear();
        case Failure(error: final error):
          _errorMessage = error.message;
      }
    } catch (_) {
      if (!_isDisposed) {
        _errorMessage = 'Não foi possível concluir o cadastro. '
            'Verifique sua conexão e tente novamente.';
      }
    } finally {
      if (!_isDisposed) {
        _isLoading = false;
        notifyListeners();
      }
    }

    if (_isDisposed || !context.mounted) return;
    if (registered) coordinator.navigateToHome(context);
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
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    server.dispose();
    super.dispose();
  }
}
