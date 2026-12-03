class User {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? location;
  final bool isAdmin;
  final String? avatarUrl;

  User({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.location,
    this.isAdmin = false,
    this.avatarUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'location': location,
      'is_admin': isAdmin ? 1 : 0,
      'avatar_url': avatarUrl,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String?,
      location: map['location'] as String?,
      isAdmin: (map['is_admin'] as int?) == 1,
      avatarUrl: map['avatar_url'] as String?,
    );
  }

  static User get mock => User(
    id: '1',
    name: 'Amadou Diallo',
    email: 'amadou.diallo@example.com',
    phone: '+226 70 12 34 56',
    location: 'Ouagadougou',
  );
}
