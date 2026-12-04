import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:treinae_core/treinae_core.dart';

class AuthStorage implements SessionStorage {
  const AuthStorage();

  static const String _sessionKey = 'treinae_auth_session';

  @override
  Future<Session?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_sessionKey);

    if (jsonString == null) {
      return null;
    }

    try {
      final json = jsonDecode(jsonString) as Map<String, dynamic>;
      return Session.fromJson(json);
    } catch (_) {
      // Descarta os dados caso a sessão salva esteja inválida.
      await prefs.remove(_sessionKey);
      return null;
    }
  }

  @override
  Future<void> write(Session session) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(session.toJson());

    final saved = await prefs.setString(_sessionKey, jsonString);

    if (!saved) {
      throw StateError('Não foi possível salvar a sessão.');
    }
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    final removed = await prefs.remove(_sessionKey);

    if (!removed) {
      throw StateError('Não foi possível apagar a sessão.');
    }
  }

  /// Recupera o token no formato usado nas requisições da API.
  Future<String?> readAuthCode() async {
    final session = await read();
    return session?.authorizationHeader;
  }
}