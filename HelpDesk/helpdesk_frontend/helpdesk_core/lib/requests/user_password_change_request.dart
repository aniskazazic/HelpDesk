class UserPasswordChangeRequest {
  final String password; // trenutna lozinka
  final String newPassword;
  final String newPasswordConfirmation;

  const UserPasswordChangeRequest({
    required this.password,
    required this.newPassword,
    required this.newPasswordConfirmation,
  });

  Map<String, dynamic> toJson() => {
    'password': password,
    'newPassword': newPassword,
    'newPasswordConfirmation': newPasswordConfirmation,
  };
}
