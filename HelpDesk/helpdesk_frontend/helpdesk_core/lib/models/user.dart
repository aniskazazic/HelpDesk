import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class User {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String username;
  final String? phoneNumber;
  final DateTime? birthDate;
  final String? profilePicture;
  final bool isActive;
  final DateTime createdAt;
  @JsonKey(defaultValue: <String>[])
  final List<String> roles;

  User({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.username,
    this.phoneNumber,
    this.birthDate,
    this.profilePicture,
    required this.isActive,
    required this.createdAt,
    required this.roles,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);

  bool hasRole(String role) => roles.contains(role);
}
