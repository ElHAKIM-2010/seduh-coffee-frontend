import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'api_exception.dart';
import 'session_storage.dart';

class ApiClient {
  final SessionStorage _session;
  final http.Client _client;
  final void Function()? onUnauthorized;

  ApiClient(this._session, {http.Client? client, this.onUnauthorized})
    : _client = client ?? http.Client();

  Future<Map<String, dynamic>> get(String path) {
    return _send('GET', path);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String>? headers,
  }) {
    return _send('POST', path, body: body, headers: headers);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    required Map<String, dynamic> body,
  }) {
    return _send('PUT', path, body: body);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    required Map<String, dynamic> body,
  }) {
    return _send('PATCH', path, body: body);
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send('DELETE', path);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? headers,
  }) async {
    final request = http.Request(
      method,
      Uri.parse('${ApiConfig.baseUrl}$path'),
    );
    request.headers['Accept'] = 'application/json';

    if (headers != null) {
      request.headers.addAll(headers);
    }

    final token = _session.token;
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    try {
      final streamedResponse = await _client
          .send(request)
          .timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamedResponse);

      dynamic decoded;
      if (response.body.isNotEmpty) {
        decoded = jsonDecode(response.body);
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final serverMessage = decoded is Map<String, dynamic>
            ? decoded['message']
            : null;

        if (response.statusCode == 401 && token != null && token.isNotEmpty) {
          onUnauthorized?.call();
        }

        throw ApiException(
          serverMessage?.toString() ?? 'Permintaan ke server gagal',
          statusCode: response.statusCode,
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Format respons server tidak sesuai');
      }

      return decoded;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Server terlalu lama merespons. Periksa koneksi kamu.',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Pastikan backend sedang aktif.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Koneksi ke server terputus. Periksa jaringan kamu.',
      );
    } on FormatException {
      throw const ApiException('Data dari server tidak dapat dibaca');
    }
  }
}
