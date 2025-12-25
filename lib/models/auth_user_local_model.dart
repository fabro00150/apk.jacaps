class AuthUserLocal {
  final int id;
  final String username;
  final String? firstName;
  final String? lastName;
  final String? email;
  final String accessToken;
  final String refreshToken;

  AuthUserLocal({
    required this.id,
    required this.username,
    this.firstName,
    this.lastName,
    this.email,
    required this.accessToken,
    required this.refreshToken,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'username': username,
    'first_name': firstName,
    'last_name': lastName,
    'email': email,
    'access_token': accessToken,
    'refresh_token': refreshToken,
  };

  factory AuthUserLocal.fromMap(Map<String, dynamic> map) => AuthUserLocal(
    id: map['id'] as int,
    username: map['username'] as String,
    firstName: map['first_name'] as String?,
    lastName: map['last_name'] as String?,
    email: map['email'] as String?,
    accessToken: map['access_token'] as String,
    refreshToken: map['refresh_token'] as String,
  );
}
