import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';

class AppSession {
  static String userName = 'Admin';
  static String farmName = 'Hacienda El Paraiso';
  static String? userEmail;
  static String? accessToken;
  static String? role;
  static int? farmId;
  static List<String>? permissions;
  static bool isOfflineSession = false;

  static bool get isDueno => role == 'DUENO';
  static bool get isAdmin => role == null || role == 'ADMIN' || role == 'DUENO';
  static bool canAccess(String module) => permissions == null || permissions!.contains(module);

  static Future<void> saveSession(String token, {String? email}) async {
    accessToken = token;
    isOfflineSession = false;
    if (email != null && email.trim().isNotEmpty) {
      userEmail = email.trim().toLowerCase();
    }
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('gavac_access_token', token);
      if (userEmail != null) {
        await p.setString('gavac_session_email', userEmail!);
      }
    } catch (_) {}
  }

  static Future<void> restoreFromOfflineRecord({
    required String token,
    required String userName,
    required String farmName,
    required String? role,
    required int? farmId,
    required List<String> permissions,
    String? email,
  }) async {
    accessToken = token;
    AppSession.userName = userName;
    AppSession.farmName = farmName;
    AppSession.role = role;
    AppSession.farmId = farmId;
    AppSession.permissions = permissions.toList();
    isOfflineSession = true;
    if (email != null && email.trim().isNotEmpty) {
      userEmail = email.trim().toLowerCase();
    }
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('gavac_access_token', token);
      if (userEmail != null) {
        await p.setString('gavac_session_email', userEmail!);
      }
    } catch (_) {}
  }

  static Future<bool> tryRestoreSession() async {
    try {
      final p = await SharedPreferences.getInstance();
      final token = p.getString('gavac_access_token');
      userEmail = p.getString('gavac_session_email');
      if (token == null || token.isEmpty) {
        await clear();
        return false;
      }
      accessToken = token;
      await loadProfile();
      return accessToken != null;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await clear();
        return false;
      }
      if (accessToken != null) {
        isOfflineSession = true;
        return true;
      }
      return false;
    } catch (_) {
      await clear();
      return false;
    }
  }

  static Future<void> loadProfile() async {
    final token = accessToken;
    if (token == null || token.isEmpty) return;
    try {
      final me = await ApiClient.get('/api/v1/auth/me', token: token) as Map<String, dynamic>;
      userName = me['full_name'] as String? ?? userName;
      final emailFromApi = me['email'] as String?;
      if (emailFromApi != null && emailFromApi.trim().isNotEmpty) {
        userEmail = emailFromApi.trim().toLowerCase();
      }
      role = me['role'] as String?;
      farmId = me['farm_id'] as int?;
      final rawPermissions = me['permissions'] as List<dynamic>? ?? const [];
      AppSession.permissions = rawPermissions.cast<String>().toList();
      if (farmId != null) {
        final farms = await ApiClient.get('/api/v1/farms', token: token) as List<dynamic>;
        for (final farm in farms) {
          if (farm is Map<String, dynamic> && farm['id'] == farmId) {
            farmName = farm['name'] as String;
          }
        }
      }
      isOfflineSession = false;
    } catch (e) {
      if (e is ApiException && (e.statusCode == 401 || e.statusCode == 403)) {
        await clear();
        rethrow;
      }
      if (e is ApiException && e.statusCode == 0) isOfflineSession = true;
      debugPrint('No se pudo cargar el perfil del usuario: $e');
    }
  }

  static Future<void> clear() async {
    userName = 'Admin';
    farmName = 'Hacienda El Paraiso';
    userEmail = null;
    accessToken = null;
    role = null;
    farmId = null;
    permissions = null;
    isOfflineSession = false;
    try {
      final p = await SharedPreferences.getInstance();
      await p.remove('gavac_access_token');
      await p.remove('gavac_session_email');
    } catch (_) {}
  }
}
