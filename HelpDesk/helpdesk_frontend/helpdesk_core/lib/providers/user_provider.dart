import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../requests/user_password_change_request.dart';
import '../services/api_config.dart';
import 'base_provider.dart';

class UserProvider extends BaseProvider<User> {
  UserProvider() : super("User");

  @override
  User fromJson(dynamic json) => User.fromJson(json);

  /// GET /User/me — puni profil ulogovanog korisnika.
  Future<User> getMe() async {
    final response = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/User/me"),
      headers: createHeaders(),
    );
    validateResponse(response);
    return fromJson(jsonDecode(response.body));
  }

  /// POST /User/change-password — uvijek za ulogovanog korisnika.
  Future<void> changePassword(UserPasswordChangeRequest request) async {
    final response = await http.post(
      Uri.parse("${ApiConfig.baseUrl}/User/change-password"),
      headers: createHeaders(),
      body: jsonEncode(request),
    );
    validateResponse(response);
  }
}
