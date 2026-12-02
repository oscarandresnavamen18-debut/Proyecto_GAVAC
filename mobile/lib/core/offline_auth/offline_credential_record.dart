class OfflineCredentialRecord {
  const OfflineCredentialRecord({
    required this.email,
    required this.saltBase64,
    required this.passwordHashBase64,
    required this.iterations,
    required this.accessToken,
    required this.userName,
    required this.farmName,
    required this.role,
    required this.farmId,
    required this.permissions,
    required this.updatedAtIso,
  });

  final String email;
  final String saltBase64;
  final String passwordHashBase64;
  final int iterations;
  final String accessToken;
  final String userName;
  final String farmName;
  final String? role;
  final int? farmId;
  final List<String> permissions;
  final String updatedAtIso;

  Map<String, dynamic> toJson() => {
    'email': email,
    'saltBase64': saltBase64,
    'passwordHashBase64': passwordHashBase64,
    'iterations': iterations,
    'accessToken': accessToken,
    'userName': userName,
    'farmName': farmName,
    'role': role,
    'farmId': farmId,
    'permissions': permissions,
    'updatedAtIso': updatedAtIso,
  };

  factory OfflineCredentialRecord.fromJson(Map<String, dynamic> json) =>
      OfflineCredentialRecord(
        email: (json['email'] as String? ?? '').trim().toLowerCase(),
        saltBase64: json['saltBase64'] as String? ?? '',
        passwordHashBase64: json['passwordHashBase64'] as String? ?? '',
        iterations: json['iterations'] as int? ?? 100000,
        accessToken: json['accessToken'] as String? ?? '',
        userName: json['userName'] as String? ?? 'Admin',
        farmName: json['farmName'] as String? ?? 'Hacienda El Paraíso',
        role: json['role'] as String?,
        farmId: json['farmId'] as int?,
        permissions: (json['permissions'] as List<dynamic>? ?? const [])
            .cast<String>()
            .toList(),
        updatedAtIso: json['updatedAtIso'] as String? ?? '',
      );
}
