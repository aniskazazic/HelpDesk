class RegisterRequest {
  final String firstName;
  final String lastName;
  final String email;
  final String username;
  final String password;
  final String passwordConfirmation;
  final String? phoneNumber;
  final DateTime? birthDate;

  RegisterRequest({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.username,
    required this.password,
    required this.passwordConfirmation,
    this.phoneNumber,
    this.birthDate,
  });

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'username': username,
    'password': password,
    'passwordConfirmation': passwordConfirmation,
    if (phoneNumber != null && phoneNumber!.isNotEmpty)
      'phoneNumber': phoneNumber,
    if (birthDate != null) 'birthDate': birthDate!.toIso8601String(),
  };
}
