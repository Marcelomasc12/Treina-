import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:treinae_core/treinae_core.dart';
import 'profile_coordinator.dart';
import 'profile_server.dart';

class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({required this.server, required this.coordinator,
    required this.themeNotifier}) {
    themeNotifier.addListener(_themeChanged);
  }
  final ProfileServer server;
  final ProfileCoordinator coordinator;
  final ValueNotifier<ThemeMode> themeNotifier;
  User? _user;
  User? get user => _user;
  bool _disposed = false;
  bool _loading = false;
  bool get isLoading => _loading;
  bool _saving = false;
  bool get isSaving => _saving;
  bool _expired = false;
  bool get sessionExpired => _expired;
  String? _error;
  String? get errorMessage => _error;
  String? _actionError;
  String? get actionError => _actionError;
  bool get isDark => themeNotifier.value == ThemeMode.dark;
  String get initials {
    final parts = _user?.name.trim().split(RegExp(r'\s+')) ?? [];
    if (parts.isEmpty || parts.first.isEmpty) return 'T';
    return (parts.first.substring(0, 1) +
      (parts.length > 1 ? parts.last.substring(0, 1) : '')).toUpperCase();
  }
  void _themeChanged() { if (!_disposed) notifyListeners(); }
  void clearActionError() {
    if (_disposed) return;
    _actionError = null;
  }
  void _receiveError(AppError error) {
    _actionError = error.message;
    _expired = error.code == 'unauthorized' || error.code == 'token_expired';
  }

  Future<void> load() async {
    if (_disposed || _loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await server.fetchProfile();
      if (_disposed) return;
      switch (result) {
        case Ok(value: final user): _user = user; _expired = false;
        case Failure(error: final error):
          _receiveError(error); _error = error.message;
      }
    } catch (_) {
      if (!_disposed) _error = 'Não foi possível carregar o perfil.';
    } finally {
      if (!_disposed) { _loading = false; notifyListeners(); }
    }
  }

  Future<bool> saveProfile({required String name,
    required String avatarUrl, required String goal}) async {
    if (_saving || _disposed) return false;
    final number = int.tryParse(goal.trim());
    final url = avatarUrl.trim();
    final uri = Uri.tryParse(url);
    if (name.trim().length < 2 || name.trim().length > 100) {
      _actionError = 'Informe um nome de 2 a 100 caracteres.';
    } else if (number == null || number < 1 || number > 100) {
      _actionError = 'Informe uma meta inteira de 1 a 100 treinos.';
    } else if (url.isNotEmpty && (uri == null || uri.scheme != 'https' ||
        uri.host.isEmpty || url.length > 2048)) {
      _actionError = 'Informe uma URL HTTPS válida para a foto ou deixe vazio.';
    } else {
      _actionError = null;
    }
    if (_actionError != null) { notifyListeners(); return false; }
    _saving = true;
    notifyListeners();
    try {
      final result = await server.updateProfile(name: name.trim(),
        avatarUrl: url.isEmpty ? null : url, monthlyGoal: number!);
      if (_disposed) return false;
      switch (result) {
        case Ok(value: final user): _user = user; return true;
        case Failure(error: final error): _receiveError(error); return false;
      }
    } catch (_) {
      if (!_disposed) _actionError = 'Não foi possível salvar. Tente novamente.';
      return false;
    } finally {
      if (!_disposed) { _saving = false; notifyListeners(); }
    }
  }

  Future<bool> changePassword(String current, String password,
    String confirmation) async {
    if (_saving || _disposed) return false;
    if (current.isEmpty) {
      _actionError = 'Informe sua senha atual.';
    } else if (password.length < 8 || password.length > 128) {
      _actionError = 'A nova senha deve ter de 8 a 128 caracteres.';
    } else if (password == current) {
      _actionError = 'Escolha uma senha diferente da atual.';
    } else if (password != confirmation) {
      _actionError = 'As senhas não coincidem.';
    } else { _actionError = null; }
    if (_actionError != null) { notifyListeners(); return false; }
    _saving = true;
    notifyListeners();
    try {
      final result = await server.changePassword(currentPassword: current,
        newPassword: password);
      if (_disposed) return false;
      switch (result) {
        case Ok(): return true;
        case Failure(error: final error): _receiveError(error); return false;
      }
    } catch (_) {
      if (!_disposed) _actionError = 'Não foi possível alterar a senha.';
      return false;
    } finally {
      if (!_disposed) { _saving = false; notifyListeners(); }
    }
  }

  Future<void> setDark(bool enabled) async {
    if (_saving || _disposed) return;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setBool('treinae_dark_mode', enabled);
      if (!saved) throw StateError('Falha ao salvar tema');
      if (!_disposed) themeNotifier.value = enabled ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      if (!_disposed) _error = 'Não foi possível salvar a preferência de tema.';
    } finally {
      if (!_disposed) { _saving = false; notifyListeners(); }
    }
  }

  Future<void> logout(BuildContext context) async {
    if (_saving || _disposed) return;
    _saving = true;
    _error = null;
    notifyListeners();
    bool done = false;
    try {
      final result = await server.logout();
      if (_disposed) return;
      switch (result) {
        case Ok(): done = true;
        case Failure(error: final error): _error = error.message;
      }
    } catch (_) {
      if (!_disposed) _error = 'Não foi possível sair da conta.';
    } finally {
      if (!_disposed) { _saving = false; notifyListeners(); }
    }
    if (done && !_disposed && context.mounted) coordinator.navigateToLogin(context);
  }

  void back(BuildContext context) => coordinator.navigateBack(context);
  void login(BuildContext context) => coordinator.navigateToLogin(context);
  @override
  void dispose() {
    _disposed = true;
    themeNotifier.removeListener(_themeChanged);
    server.dispose();
    super.dispose();
  }
}
