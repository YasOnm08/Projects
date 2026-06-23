import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api_client.dart';

class AuthService {
  static const _tokenKey = 'jwt_token';
  static const _loginPath = '/users/login';
  static const _tokenResponseKey = 'token';
  static const _messageResponseKey = 'message';

  static const _claimSub = 'sub';
  static const _claimUserId = 'userId';
  static const _claimUserIdSnake = 'user_id';
  static const _claimId = 'id';

  static const _missingTokenMessage = 'Kein Token in der Antwort erhalten';
  static const _loginFailedPrefix = 'Login fehlgeschlagen';
  static const _connectionErrorPrefix = 'Verbindungsfehler';

  static const _storage = FlutterSecureStorage();

  static Map<String, dynamic>? _decodeTokenPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      String payload = parts[1];
      switch (payload.length % 4) {
        case 2:
          payload += '==';
          break;
        case 3:
          payload += '=';
          break;
      }

      final decoded = utf8.decode(base64Url.decode(payload));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> getUserIdFromToken() async {
    final token = await getToken();
    if (token == null) return null;

    final payload = _decodeTokenPayload(token);
    if (payload == null) return null;

    return payload[_claimSub] as String? ??
        payload[_claimUserId] as String? ??
        payload[_claimUserIdSnake] as String? ??
        payload[_claimId] as String?;
  }

  static Future<String?> login(String email, String password) async {
    try {
      final response = await ApiClient.post(
        _loginPath,
        body: {'email': email, 'password': password},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final token = data[_tokenResponseKey] as String?;
        if (token != null) {
          await _storage.write(key: _tokenKey, value: token);
          return null;
        }
        return _missingTokenMessage;
      } else {
        final data = jsonDecode(response.body);
        return data[_messageResponseKey] as String? ??
            '$_loginFailedPrefix (${response.statusCode})';
      }
    } catch (e) {
      return '$_connectionErrorPrefix: $e';
    }
  }

  static Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }
}
