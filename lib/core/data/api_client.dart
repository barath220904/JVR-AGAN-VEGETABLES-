import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kReleaseMode;

import 'app_exception.dart';

/// Small JSON client shared by the feature repositories.
class ApiClient {
  /// The server address comes from --dart-define=API_BASE_URL. The default
  /// 10.0.2.2 is how an Android emulator reaches the computer it runs on.
  ApiClient({String? baseUrl})
      : baseUrl = (baseUrl ?? const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://10.0.2.2:8000/api/v1',
        )).replaceFirst(RegExp(r'/+$'), '');

  final String baseUrl;
  final HttpClient _http = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  /// Current access token; kept in memory only, so closing the app signs out.
  String? token;
  /// Role and worker id of the signed-in user, which decide what may be requested.
  String? role;
  String? workerId;
  /// Set by the development switch to imitate a lost connection.
  bool offline = false;
  /// The refresh in progress, shared by requests that fail at the same moment.
  Future<String>? _refreshing;

  /// Called when the server no longer accepts the session, so the app can return to sign-in.
  void Function()? onSessionExpired;

  /// Shorthands for [request], one per HTTP method.
  Future<dynamic> get(String path, {Map<String, String>? query}) => request('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, bool authenticated = true}) =>
      request('POST', path, body: body, authenticated: authenticated);

  Future<dynamic> put(String path, {Object? body}) => request('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) => request('PATCH', path, body: body);

  Future<dynamic> delete(String path) => request('DELETE', path);

  /// Sends a request and returns the decoded JSON (null for an empty reply).
  ///
  /// On 401 it renews the token once and retries. Every failure is turned into an
  /// [AppException] (or [NetworkException] / [AuthException]) with a message fit to show.
  Future<dynamic> request(String method, String path,
      {Object? body, Map<String, String>? query, bool authenticated = true, bool allowRefresh = true}) async {
    try {
      if (offline) throw const NetworkException();
      final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
      // Tokens and passwords must never travel in clear text from a release build.
      if (kReleaseMode && uri.scheme != 'https') throw const NetworkException('Release builds need an https API_BASE_URL.');
      final httpRequest = await _http.openUrl(method, uri).timeout(const Duration(seconds: 15));
      httpRequest.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (body != null) {
        httpRequest.headers.contentType = ContentType.json;
        httpRequest.write(jsonEncode(body));
      }
      if (authenticated && token != null) {
        httpRequest.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      final response = await httpRequest.close().timeout(const Duration(seconds: 20));
      final raw = await utf8.decoder.bind(response).join();
      final data = raw.trim().isEmpty ? null : jsonDecode(raw);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = _message(data) ?? 'Request failed (${response.statusCode})';
        if (response.statusCode == 401) {
          if (authenticated && allowRefresh && token != null && path != '/auth/refresh' && path != '/auth/logout') {
            try {
              token = await _refreshSession();
              return await request(method, path, body: body, query: query, authenticated: authenticated, allowRefresh: false);
            } on AuthException {
              clearSession();
              onSessionExpired?.call();
              throw AuthException('Your session expired. Please sign in again.');
            }
          }
          throw AuthException(message);
        }
        if (response.statusCode == 403 && authenticated && token != null && message == 'Account is not active') {
          clearSession();
          onSessionExpired?.call();
          throw AuthException('Your login was turned off. Ask the owner.');
        }
        if (response.statusCode >= 500) throw AppException(message);
        throw AppException(message);
      }
      return data;
    } on AppException {
      rethrow;
    } on SocketException catch (e) {
      throw NetworkException('Cannot reach the server. Check your connection and try again. (${e.message})');
    } on TimeoutException {
      throw const NetworkException('The server took too long to respond. Try again.');
    } on HttpException catch (e) {
      throw NetworkException('Cannot reach the server. Check the API address. (${e.message})');
    } on FormatException {
      throw const AppException('The server returned an invalid response.');
    }
  }

  /// Makes sure only one token refresh runs at a time.
  Future<String> _refreshSession() {
    final current = _refreshing;
    if (current != null) return current;
    final next = _performRefresh();
    _refreshing = next;
    return next.whenComplete(() => _refreshing = null);
  }

  /// Asks the server for a new token and picks up any change of role.
  Future<String> _performRefresh() async {
    final renewed = await request('POST', '/auth/refresh', allowRefresh: false);
    role = renewed['user']['role'] as String? ?? role;
    workerId = renewed['user']['worker_id']?.toString() ?? workerId;
    return renewed['token'] as String;
  }

  /// Pulls a readable message out of an error reply, including FastAPI's
  /// validation list format.
  String? _message(dynamic data) {
    if (data is! Map) return null;
    final detail = data['detail'] ?? data['message'];
    if (detail is String && detail.isNotEmpty) return detail;
    if (detail is List && detail.isNotEmpty && detail.first is Map) {
      final message = detail.first['msg'];
      if (message is String) return message;
    }
    return null;
  }

  /// Forgets the signed-in user.
  void clearSession() {
    token = null;
    role = null;
    workerId = null;
  }

  void dispose() => _http.close(force: true);
}
