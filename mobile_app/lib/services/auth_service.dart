import '../models/pg_listing_model.dart';
import '../models/user_model.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient _client;

  AuthService(this._client);

  Future<({String token, AppUser user, bool requiresOwnerSetup})> login({
    required String email,
    required String password,
    required String role,
  }) async {
    final res = await _client.post('/auth/login', body: {
      'email': email.trim().toLowerCase(),
      'password': password,
      'role': role,
    });
    final token = res['token'] as String;
    await _client.saveToken(token);
    final user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    final requiresOwnerSetup = res['requiresOwnerSetup'] as bool? ?? false;
    return (token: token, user: user, requiresOwnerSetup: requiresOwnerSetup);
  }

  Future<({String message, int cooldownSeconds, int expiresInMinutes})>
      requestPasswordRecovery(String email) async {
    final res = await _client.post('/auth/forgot-password', body: {
      'email': email.trim().toLowerCase(),
    });
    return (
      message: res['message'] as String? ??
          'If an account matches that email, a verification code has been sent.',
      cooldownSeconds: (res['cooldownSeconds'] as num?)?.toInt() ?? 60,
      expiresInMinutes: (res['expiresInMinutes'] as num?)?.toInt() ?? 10,
    );
  }

  Future<String> verifyRecoveryCode({
    required String email,
    required String code,
  }) async {
    final res = await _client.post('/auth/verify-recovery-code', body: {
      'email': email.trim().toLowerCase(),
      'code': code.trim(),
    });
    return res['message'] as String? ?? 'Verification code confirmed.';
  }

  Future<({String message, bool accountRecovered})> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final res = await _client.post('/auth/reset-password', body: {
      'email': email.trim().toLowerCase(),
      'code': code.trim(),
      'newPassword': newPassword,
    });
    return (
      message: res['message'] as String? ?? 'Password updated successfully.',
      accountRecovered: res['accountRecovered'] as bool? ?? false,
    );
  }

  Future<({String token, AppUser user})> registerUser(
    Map<String, dynamic> payload,
  ) async {
    final res = await _client.post('/auth/register/user', body: payload);
    final token = res['token'] as String;
    await _client.saveToken(token);
    final user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    return (token: token, user: user);
  }

  Future<({String token, AppUser user, PgListing pg})> registerOwner(
    Map<String, dynamic> payload,
  ) async {
    final res = await _client.post('/auth/register/owner', body: payload);
    final token = res['token'] as String;
    await _client.saveToken(token);
    final user = AppUser.fromJson(res['user'] as Map<String, dynamic>);
    final pg = PgListing.fromJson(res['pg'] as Map<String, dynamic>);
    return (token: token, user: user, pg: pg);
  }

  Future<({AppUser user, bool requiresOwnerSetup})?> restoreSession() async {
    final token = await _client.getToken();
    if (token == null || token.isEmpty) return null;
    try {
      final res = await _client.get('/auth/me');
      return (
        user: AppUser.fromJson(res['user'] as Map<String, dynamic>),
        requiresOwnerSetup: res['requiresOwnerSetup'] as bool? ?? false,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _client.clearToken();
      }
      rethrow;
    }
  }

  Future<AppUser> updateUserProfile(Map<String, dynamic> updates) async {
    final res = await _client.patch('/users/profile', body: updates);
    return AppUser.fromJson(res['profile'] as Map<String, dynamic>);
  }

  Future<AppUser> updateOwnerProfile(Map<String, dynamic> updates) async {
    final res = await _client.patch('/owners/profile', body: updates);
    return AppUser.fromJson(res['profile'] as Map<String, dynamic>);
  }

  Future<void> logout({String? deviceToken}) async {
    try {
      await _client.post('/auth/logout', body: {
        'deviceToken': ?deviceToken,
      });
    } catch (_) {
      // Clear local session even if server is temporarily unreachable
    } finally {
      await _client.clearToken();
    }
  }

  Future<void> deleteAccount() async {
    await _client.delete('/auth/account');
    await _client.clearToken();
  }
}
