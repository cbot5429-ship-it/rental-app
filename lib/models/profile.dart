/// A user profile row from the `profiles` table.
class Profile {
  const Profile({
    required this.id,
    this.fullName,
    this.phone,
    this.avatarUrl,
    this.isAdmin = false,
  });

  final String id;
  final String? fullName;
  final String? phone;
  final String? avatarUrl;
  final bool isAdmin;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: (json['id'] ?? '').toString(),
      fullName: json['full_name']?.toString(),
      phone: json['phone']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      isAdmin: json['is_admin'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'phone': phone,
    'avatar_url': avatarUrl,
    'is_admin': isAdmin,
  };

  Profile copyWith({
    String? id,
    String? fullName,
    String? phone,
    String? avatarUrl,
    bool? isAdmin,
  }) {
    return Profile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }
}
