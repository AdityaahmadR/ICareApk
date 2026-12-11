class RegisterRequestModel {
  final String fullName;
  final String email;
  final String phoneNumber;
  final String password;

  RegisterRequestModel({
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': fullName.trim(),
      'email': email.trim(),
      'phone': phoneNumber.trim(),
      'password': password,
    };
  }
}