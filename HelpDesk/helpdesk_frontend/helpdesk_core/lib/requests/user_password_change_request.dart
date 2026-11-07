class UserPasswordChangeRequest {
  final String password; // trenutna lozinka
  final String newPassword;
  final String confirmNewPassword;

  const UserPasswordChangeRequest({
    required this.password,
    required this.newPassword,
    required this.confirmNewPassword,
  });

  Map<String, dynamic> toJson() => {
    'password': password,
    'newPassword': newPassword,
    'confirmNewPassword': confirmNewPassword,
  };
}
