import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const defaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.25.226/Appdev/AppDev_finalproject/api/v1',
);

class ApiException implements Exception {
  const ApiException(this.message, this.statusCode);
  final String message;
  final int statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();
  static const _tokenKey = 'mindmender_api_token';
  static const _baseUrlKey = 'mindmender_api_base_url';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  final http.Client _client = http.Client();
  String? _token;
  String _baseUrl = defaultApiBaseUrl;

  String? get token => _token;
  String get baseUrl => _baseUrl;

  Future<void> restoreSettings() async {
    final storedUrl = await _storage.read(key: _baseUrlKey);
    if (storedUrl != null && _isValidBaseUrl(storedUrl)) {
      _baseUrl = _normalizeBaseUrl(storedUrl);
    }
  }

  Future<void> setBaseUrl(String value) async {
    final normalized = _normalizeBaseUrl(value);
    if (!_isValidBaseUrl(normalized)) {
      throw const ApiException(
        'Enter a valid server URL, including http:// or https:// and /api/v1.',
        0,
      );
    }
    _baseUrl = normalized;
    await _storage.write(key: _baseUrlKey, value: normalized);
  }

  static String _normalizeBaseUrl(String value) =>
      value.trim().replaceFirst(RegExp(r'/+$'), '');

  static bool _isValidBaseUrl(String value) {
    final uri = Uri.tryParse(_normalizeBaseUrl(value));
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        uri.path.endsWith('/api/v1') &&
        uri.query.isEmpty &&
        uri.fragment.isEmpty;
  }

  Future<void> restoreToken() async {
    _token = await _storage.read(key: _tokenKey);
  }

  Future<void> saveToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  Future<dynamic> get(String path) => _send('GET', path);
  Future<dynamic> post(String path, Map<String, dynamic> body) =>
      _send('POST', path, body: body);
  Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _send('PUT', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (_token != null) headers['Authorization'] = 'Bearer $_token';

    late http.Response response;
    try {
      switch (method) {
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 12));
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: jsonEncode(body))
              .timeout(const Duration(seconds: 12));
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 12));
        default:
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 12));
      }
    } on TimeoutException {
      throw ApiException(
        'The server at ${uri.host}:${uri.port} did not respond within 12 seconds. '
        'Check that your phone and computer are on the same Wi-Fi and Apache is running.',
        0,
      );
    } catch (error) {
      throw ApiException(
        'Could not connect to ${uri.host}:${uri.port}. '
        'Check the server URL, Wi-Fi, and Windows Firewall. ($error)',
        0,
      );
    }

    final Map<String, dynamic> payload;
    try {
      payload = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(
        'The server returned an invalid response.',
        response.statusCode,
      );
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        payload['success'] != true) {
      throw ApiException(
        payload['message'] as String? ?? 'Request failed.',
        response.statusCode,
      );
    }
    return payload['data'];
  }

  Future<Uint8List> getBytes(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      throw const ApiException('The server returned an invalid sound URL.', 0);
    }

    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'audio/wav'})
          .timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          'The sound file could not be downloaded (HTTP ${response.statusCode}).',
          response.statusCode,
        );
      }
      if (response.bodyBytes.isEmpty) {
        throw const ApiException('The server returned an empty sound file.', 0);
      }
      return response.bodyBytes;
    } on TimeoutException {
      throw const ApiException(
        'Downloading the sound timed out. Check the server and Wi-Fi.',
        0,
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException('Could not download the sound. $error', 0);
    }
  }

  Future<bool> discoverServer() async {
    final candidates = <String>{};
    candidates.add(_baseUrl);

    if (defaultApiBaseUrl != _baseUrl) {
      candidates.add(defaultApiBaseUrl);
    }

    for (final candidate in candidates.toList()) {
      if (await _probeServer(candidate)) {
        await setBaseUrl(candidate);
        return true;
      }
    }

    final emulatorUrl = 'http://10.0.2.2/Appdev/AppDev_finalproject/api/v1';
    if (await _probeServer(emulatorUrl)) {
      await setBaseUrl(emulatorUrl);
      return true;
    }

    String? seed;
    for (final candidate in candidates) {
      final host = Uri.tryParse(candidate)?.host;
      if (host != null && host.contains('.')) {
        seed = host;
        break;
      }
    }

    if (seed != null) {
      final parts = seed.split('.');
      if (parts.length == 4) {
        final subnet = parts.take(3).join('.');
        for (var start = 1; start <= 254; start += 32) {
          final stop = start + 31 > 254 ? 254 : start + 31;
          final probes = <Future<void>>[];
          String? found;
          for (var last = start; last <= stop; last++) {
            if ('$subnet.$last' == seed) continue;
            final candidate =
                'http://$subnet.$last/Appdev/AppDev_finalproject/api/v1';
            probes.add(() async {
              if (found == null && await _probeServer(candidate)) {
                found = candidate;
              }
            }());
          }
          await Future.wait(probes);
          if (found != null) {
            await setBaseUrl(found!);
            return true;
          }
        }
      }
    }

    return false;
  }

  Future<bool> _probeServer(String baseUrl) async {
    final uri = Uri.tryParse('$baseUrl/health');
    if (uri == null) return false;

    try {
      final response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(milliseconds: 900));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      final payload = jsonDecode(response.body);
      return payload is Map && payload['success'] == true;
    } catch (_) {
      return false;
    }
  }
}
