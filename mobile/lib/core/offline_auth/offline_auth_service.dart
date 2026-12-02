import 'offline_auth_store.dart';
import 'offline_credential_record.dart';
import 'password_hasher.dart';

class OfflineAuthResult {
  const OfflineAuthResult({
    required this.success,
    required this.record,
    this.message,
  });

  final bool success;
  final OfflineCredentialRecord? record;
  final String? message;
}

class OfflineAuthService {
  OfflineAuthService({OfflineAuthStore? store})
      : _store = store ?? OfflineAuthStore();

  final OfflineAuthStore _store;

  Future<void> enrollAfterOnlineLogin({
    required String email,
    required String password,
    required String accessToken,
    required String userName,
    required String farmName,
    required String? role,
    required int? farmId,
    required List<String> permissions,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final saltBase64 = PasswordHasher.generateSaltBase64();
    const iterations = PasswordHasher.defaultIterations;
    final passwordHashBase64 = PasswordHasher.hashPassword(
      password: password,
      saltBase64: saltBase64,
      iterations: iterations,
    );

    final record = OfflineCredentialRecord(
      email: normalizedEmail,
      saltBase64: saltBase64,
      passwordHashBase64: passwordHashBase64,
      iterations: iterations,
      accessToken: accessToken,
      userName: userName,
      farmName: farmName,
      role: role,
      farmId: farmId,
      permissions: permissions,
      updatedAtIso: DateTime.now().toUtc().toIso8601String(),
    );

    await _store.saveCredential(record);
  }

  Future<OfflineAuthResult> authenticateOffline({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final record = await _store.getCredential(normalizedEmail);
    if (record == null) {
      return const OfflineAuthResult(
        success: false,
        record: null,
        message: 'Sin conexion y sin sesion previa guardada para este correo.',
      );
    }

    final isValid = PasswordHasher.verifyPassword(
      password: password,
      saltBase64: record.saltBase64,
      expectedHashBase64: record.passwordHashBase64,
      iterations: record.iterations,
    );

    if (!isValid) {
      return const OfflineAuthResult(
        success: false,
        record: null,
        message: 'Correo o contrasena incorrectos.',
      );
    }

    return OfflineAuthResult(success: true, record: record);
  }
}
