import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../result/result.dart';

class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  // Será preenchido depois que o usuário fizer login.
  String? token;

  Future<Result<Object?>> get(String path) {
    return _request('GET', path);
  }

  Future<Result<Object?>> post(
      String path, {
        Map<String, dynamic>? body,
      }) {
    return _request('POST', path, body: body);
  }

  Future<Result<Object?>> put(
      String path, {
        Map<String, dynamic>? body,
      }) {
    return _request('PUT', path, body: body);
  }

  Future<Result<Object?>> delete(String path) {
    return _request('DELETE', path);
  }

  Future<Result<Object?>> _request(
      String method,
      String path, {
        Map<String, dynamic>? body,
      }) async {
    try {
      final base = baseUrl.replaceFirst(RegExp(r'/+$'), '');
      final endpoint = path.startsWith('/') ? path : '/$path';
      final uri = Uri.parse('$base$endpoint');

      final request = http.Request(method, uri);

      request.headers['Accept'] = 'application/json';

      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }

      final currentToken = token;

      if (currentToken != null && currentToken.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $currentToken';
      }

      // O limite inclui o envio e a leitura completa da resposta.
      final response = await (() async {
        final streamedResponse = await _client.send(request);
        return await http.Response.fromStream(streamedResponse);
      })().timeout(timeout);

      final text = utf8.decode(response.bodyBytes);

      Object? data;

      if (text.trim().isNotEmpty) {
        try {
          data = jsonDecode(text);
        } on FormatException {
          return const Failure<Object?>(
            AppError(
              code: 'invalid_response',
              message: 'O servidor retornou uma resposta inválida.',
            ),
          );
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Ok<Object?>(data);
      }

      // Formato de erro do mock:
      // {"error": {"code": "...", "message": "..."}}
      if (data is Map<String, dynamic>) {
        final error = data['error'];

        if (error is Map<String, dynamic>) {
          return Failure<Object?>(
            AppError(
              code: error['code'] is String
                  ? error['code'] as String
                  : 'http_${response.statusCode}',
              message: error['message'] is String
                  ? error['message'] as String
                  : 'Não foi possível concluir a solicitação.',
            ),
          );
        }
      }

      return Failure<Object?>(
        AppError(
          code: 'http_${response.statusCode}',
          message: 'Não foi possível concluir a solicitação '
              '(HTTP ${response.statusCode}).',
        ),
      );
    } on TimeoutException {
      return const Failure<Object?>(
        AppError(
          code: 'timeout',
          message: 'O servidor demorou para responder. Tente novamente.',
        ),
      );
    } on http.ClientException {
      return const Failure<Object?>(
        AppError(
          code: 'connection_error',
          message: 'Não foi possível conectar ao servidor. '
              'Verifique a conexão e se o mock está rodando.',
        ),
      );
    } catch (_) {
      return const Failure<Object?>(
        AppError(
          code: 'unexpected_error',
          message: 'Ocorreu um erro inesperado na comunicação.',
        ),
      );
    }
  }

  void close() {
    _client.close();
  }
}