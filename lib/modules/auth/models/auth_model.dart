class AuthModel {
  final String accessToken;
  final String refreshToken;
  final String role;
  final String firstName;
  final String lastName;
  final String email;

  AuthModel({
    required this.accessToken,
    required this.refreshToken,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.email,
  });

  factory AuthModel.fromJson(Map<String, dynamic> json) => AuthModel(
        accessToken:  json['accessToken'],
        refreshToken: json['refreshToken'],
        role:         json['user']['role'] ?? 'CUSTOMER',
        firstName:    json['user']['firstName'] ?? '',
        lastName:     json['user']['lastName'] ?? '',
        email:        json['user']['email'] ?? '',
      );
}