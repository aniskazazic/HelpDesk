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

/*
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      firstName: json['firstName'],
      lastName: json['lastName'],
      email: json['email'],
      username: json['username'],
      phoneNumber: json['phoneNumber'],
      birthDate: json['birthDate'] != null ? DateTime.parse(json['birthDate']) : null,
      profilePicture: json['profilePicture'],
      isActive: json['isActive'],
      createdAt: DateTime.parse(json['createdAt']),
      roles: List<String>.from(json['roles'] ?? []),
    );
  }
  */

  bool hasRole(String role) => roles.contains(role);
}