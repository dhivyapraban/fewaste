class UserModel {
  final String id;
  final String email;
  final int impactScore;
  final String theme;
  final String? oauthProvider;

  UserModel({
    required this.id,
    required this.email,
    required this.impactScore,
    required this.theme,
    this.oauthProvider,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      impactScore: json['impact_score'] ?? 0,
      theme: json['theme'] ?? 'system',
      oauthProvider: json['oauth_provider'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'impact_score': impactScore,
      'theme': theme,
      'oauth_provider': oauthProvider,
    };
  }
}
