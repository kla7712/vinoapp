enum WineExperience { principiante, aficionado, entusiasta, sommelier }

extension WineExperienceExtension on WineExperience {
  String get label {
    switch (this) {
      case WineExperience.principiante:
        return 'Principiante';
      case WineExperience.aficionado:
        return 'Aficionado';
      case WineExperience.entusiasta:
        return 'Entusiasta';
      case WineExperience.sommelier:
        return 'Sommelier';
    }
  }

  String get emoji {
    switch (this) {
      case WineExperience.principiante:
        return '🌱';
      case WineExperience.aficionado:
        return '🍷';
      case WineExperience.entusiasta:
        return '🥂';
      case WineExperience.sommelier:
        return '🏆';
    }
  }
}

class AppUser {
  final String id; // Firebase Auth UID
  final String name;
  final String email;
  final WineExperience experience;
  final List<String> favoriteTypes;
  final String? bio;
  final DateTime createdAt;

  AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.experience,
    required this.favoriteTypes,
    this.bio,
    required this.createdAt,
  });

  AppUser copyWith({
    String? name,
    String? email,
    WineExperience? experience,
    List<String>? favoriteTypes,
    String? bio,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      experience: experience ?? this.experience,
      favoriteTypes: favoriteTypes ?? this.favoriteTypes,
      bio: bio ?? this.bio,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'email': email,
        'experience': experience.index,
        'favoriteTypes': favoriteTypes,
        'bio': bio,
        'createdAt': createdAt.toIso8601String(),
      };

  factory AppUser.fromFirestore(String uid, Map<String, dynamic> data) =>
      AppUser(
        id: uid,
        name: data['name'] ?? '',
        email: data['email'] ?? '',
        experience: WineExperience.values[
          ((data['experience'] as int?) ?? 1).clamp(0, WineExperience.values.length - 1)],
        favoriteTypes: List<String>.from(data['favoriteTypes'] ?? []),
        bio: data['bio'],
        createdAt: data['createdAt'] != null
            ? DateTime.parse(data['createdAt'])
            : DateTime.now(),
      );
}
