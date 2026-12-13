enum UserRole { USER, LECTURER, ADMIN }

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    this.avatarUrl,
    required this.role,
  });

  final String id;
  final String name;
  final String email;
  final String? avatarUrl;
  final UserRole role;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'].toString(),
    name: (json['username'] ?? '') as String,
    email: json['gmail'] ?? '',
    avatarUrl: json['avatarUrl'] as String?,
    // Parse role từ backend (nếu backend không trả thì mặc định là USER)
    role: UserRole.values.firstWhere(
      (e) => e.name == json['role'],
      orElse: () => UserRole.USER,
    ),
  );
}

class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    required this.user,
    this.refreshToken,
  });

  final String accessToken;
  final String? refreshToken; // backend chưa trả refreshToken
  final AuthUser user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String?,
    user: AuthUser.fromJson(json['user'] as Map<String, dynamic>),
  );
}

/// Lỗi có câu thông báo sẵn để hiện cho người dùng.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}
