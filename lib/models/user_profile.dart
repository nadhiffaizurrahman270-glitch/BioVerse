/// Profil pengguna dari `GET /users/me`.
class UserProfile {
  final int id;
  final String name;
  final String email;
  final int avatarIndex;
  final int xp;
  final String role;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.avatarIndex = 0,
    this.xp = 0,
    this.role = 'student',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    String text(dynamic v, String fallback) {
      final s = v is String ? v.trim() : '';
      return s.isEmpty ? fallback : s;
    }

    int number(dynamic v) => v is num ? v.toInt() : 0;

    return UserProfile(
      id: number(json['id']),
      name: text(json['name'] ?? json['nama'] ?? json['username'], 'Explorer'),
      email: text(json['email'], ''),
      avatarIndex: number(json['avatar_index'] ?? json['avatarIndex']),
      xp: number(json['xp']),
      role: text(json['role'], 'student'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'avatar_index': avatarIndex,
        'xp': xp,
        'role': role,
      };

  UserProfile copyWith({String? name, int? avatarIndex}) => UserProfile(
        id: id,
        name: name ?? this.name,
        email: email,
        avatarIndex: avatarIndex ?? this.avatarIndex,
        xp: xp,
        role: role,
      );
}
