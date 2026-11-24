import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:jwt_decoder/jwt_decoder.dart';
import '../exceptions/api_exception.dart';
import '../services/api_config.dart';
import '../requests/register_request.dart';
import '../requests/forgot_password_request.dart';
import '../requests/reset_password_request.dart';

class AuthProvider extends ChangeNotifier {
  static String? _accessToken;
  static String? _refreshToken;
  static Map<String, dynamic>? _decodedToken;
  static bool _isAuthenticated = false;

  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;
  static bool get isAuthenticated => _isAuthenticated;
  static Map<String, dynamic>? get decodedToken => _decodedToken;

  static int? get currentUserId {
    final id = _decodedToken?['Id'];
    return id != null ? int.tryParse(id.toString()) : null;
  }

  static String? get currentUserFirstName => _decodedToken?['FirstName'];
  static String? get currentUserLastName => _decodedToken?['LastName'];
  static String? get currentUserEmail => _decodedToken?['Email'];

  /// Uloge mogu doći kao string (jedna rola) ili lista (više rola) u JWT-u.
  /// TODO: potvrditi tačan naziv claim-a nakon dekodiranja pravog tokena (jwt.io).
  static List<String> get currentUserRoles {
    final raw = _decodedToken?['role'] ?? _decodedToken?['Role'];
    if (raw == null) return [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return [raw.toString()];
  }

  static bool get isAdmin => currentUserRoles.contains('Admin');
  static bool get isAgent => currentUserRoles.contains('Agent');
  static bool get isUser => currentUserRoles.contains('User');

  Future<void> login(String username, String password) async {
    final url = "${ApiConfig.baseUrl}/Access/Login";
    final response = await http.post(
      Uri.parse(url),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"username": username, "password": password}),
    );

    _validateLoginResponse(response);

    final data = jsonDecode(response.body);
    _accessToken = data['accessToken'];
    _refreshToken = data['refreshToken'];
    _decodedToken = JwtDecoder.decode(_accessToken!);
    _isAuthenticated = true;

    notifyListeners();
  }

  Future<void> register(RegisterRequest request) async {
    final response = await http.post(
      Uri.parse("${ApiConfig.baseUrl}/Access/Register"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final parsed = ApiErrorParser.messageFromBody(response.body);
    throw ApiClientException(
      parsed ?? 'Registracija nije uspjela, molimo pokušajte kasnije.',
    );
  }

  /// Traži kod za reset lozinke. Server uvijek odgovara isto, bez obzira da li
  /// račun postoji (ne otkriva koji emailovi su registrovani).
  Future<void> forgotPassword(ForgotPasswordRequest request) async {
    await _postAnonymous(
      '/Access/ForgotPassword',
      request.toJson(),
      'Slanje koda nije uspjelo, molimo pokušajte kasnije.',
    );
  }

  /// Provjerava kod iz maila i postavlja novu lozinku.
  Future<void> resetPassword(ResetPasswordRequest request) async {
    await _postAnonymous(
      '/Access/ResetPassword',
      request.toJson(),
      'Promjena lozinke nije uspjela, molimo pokušajte kasnije.',
    );
  }

  Future<void> _postAnonymous(
    String path,
    Map<String, dynamic> body,
    String fallbackMessage,
  ) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}$path'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final parsed = ApiErrorParser.messageFromBody(response.body);
    throw ApiClientException(parsed ?? fallbackMessage);
  }

  Future<bool> renewSession() async {
    if (_refreshToken == null) return false;

    try {
      final url = "${ApiConfig.baseUrl}/Access/LoginWithRefreshToken";
      final response = await http.post(
        Uri.parse(url),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"refreshToken": _refreshToken}),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        _accessToken = data['accessToken'];
        _refreshToken = data['refreshToken'];
        _decodedToken = JwtDecoder.decode(_accessToken!);
        notifyListeners();
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  void logout() {
    _accessToken = null;
    _refreshToken = null;
    _decodedToken = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  void _validateLoginResponse(http.Response response) {
    debugPrint('LOGIN ${response.statusCode}: ${response.body}'); // PRIVREMENO

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final parsed = ApiErrorParser.messageFromBody(response.body);
    if (parsed != null) throw ApiClientException(parsed);

    if (response.statusCode == 400 || response.statusCode == 401) {
      throw ApiClientException('Pogrešno korisničko ime ili lozinka.');
    }
    throw ApiClientException('Nešto se desilo, molimo pokušajte kasnije.');
  }
}
