import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../services/api_config.dart';
import 'base_provider.dart';

class UserProvider extends BaseProvider<User> {
  UserProvider() : super("User");

  @override
  User fromJson(dynamic json) => User.fromJson(json);

  /// GET /User/me — puni profil ulogovanog korisnika (backend ima ovaj endpoint,
  /// video sam ga u UserController). Koristi ovo umjesto nagađanja iz tokena.
  Future<User> getMe() async {
    final response = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/User/me"),
      headers: createHeaders(),
    );
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }
}
