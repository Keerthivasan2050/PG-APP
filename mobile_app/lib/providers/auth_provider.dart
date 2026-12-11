import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:material_ui/material_ui.dart';
import '../models/pg_listing_model.dart';
import '../models/user_model.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/pg_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final PgService _pgService;

  AppUser? _user;
  bool _isLoading = false;
  bool _sessionRestored = false;
  bool _requiresOwnerSetup = false;
  String? _error;

  AuthProvider(this._authService, this._pgService);

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isOwner => _user?.isOwner ?? false;
  bool get isUser => _user?.isUser ?? false;
  bool get isLoading => _isLoading;
  bool get sessionRestored => _sessionRestored;
  bool get requiresOwnerSetup => _requiresOwnerSetup;
  String? get error => _error;

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  String _formatUnexpectedError(Object e) {
    if (kDebugMode) {
      debugPrint('[AuthProvider] Unexpected error: $e');
    }
    return 'Unable to complete request right now. Please check your connection and try again.';
  }

  void markOwnerSetupComplete() {
    _requiresOwnerSetup = false;
    notifyListeners();
  }

  Future<void> restoreSession() async {
    try {
      final session = await _authService.restoreSession();
      _user = session?.user;
      _requiresOwnerSetup = session?.requiresOwnerSetup ?? false;
      if (_user != null) {
        await _syncDeviceToken();
      }
    } catch (_) {
      // Keep user unauthenticated if offline or expired
    } finally {
      _sessionRestored = true;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    required String role,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _authService.login(
        email: email,
        password: password,
        role: role,
      );
      _user = result.user;
      _requiresOwnerSetup = result.requiresOwnerSetup;
      await _syncDeviceToken();
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _formatUnexpectedError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<({String message, int cooldownSeconds, int expiresInMinutes})?>
      requestPasswordRecovery(String email) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _authService.requestPasswordRecovery(email);
      _isLoading = false;
      notifyListeners();
      return res;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = _formatUnexpectedError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> verifyRecoveryCode({
    required String email,
    required String code,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _authService.verifyRecoveryCode(email: email, code: code);
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _formatUnexpectedError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<({String message, bool accountRecovered})?> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _authService.resetPassword(
        email: email,
        code: code,
        newPassword: newPassword,
      );
      _isLoading = false;
      notifyListeners();
      return res;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = _formatUnexpectedError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> registerUser(Map<String, dynamic> payload) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _authService.registerUser(payload);
      _user = result.user;
      _requiresOwnerSetup = false;
      await _syncDeviceToken();
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _formatUnexpectedError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<PgListing?> registerOwner(Map<String, dynamic> payload) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _authService.registerOwner(payload);
      _user = result.user;
      _requiresOwnerSetup = false;
      await _syncDeviceToken();
      _isLoading = false;
      notifyListeners();
      return result.pg;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _error = _formatUnexpectedError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    if (_user == null) return false;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      if (_user!.isOwner) {
        _user = await _authService.updateOwnerProfile(updates);
      } else {
        _user = await _authService.updateUserProfile(updates);
      }
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = _formatUnexpectedError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    final token = NotificationService.instance.fcmToken;
    await _authService.logout(deviceToken: token);
    _pgService.clearCache();
    _user = null;
    _requiresOwnerSetup = false;
    _error = null;
    notifyListeners();
  }

  Future<bool> deleteAccount() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _authService.deleteAccount();
      _pgService.clearCache();
      _user = null;
      _requiresOwnerSetup = false;
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _syncDeviceToken() async {
    final token = NotificationService.instance.fcmToken;
    if (token == null || token.isEmpty) return;
    try {
      final platform = kIsWeb
          ? 'web'
          : Platform.isIOS
              ? 'ios'
              : 'android';
      await _pgService.registerDeviceToken(token, platform: platform);
    } catch (_) {}
  }
}
