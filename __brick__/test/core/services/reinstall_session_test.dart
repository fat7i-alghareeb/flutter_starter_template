import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:{{project_name}}/core/services/session/auth_manager.dart';
import 'package:{{project_name}}/core/services/session/auth_state_notifier.dart';
import 'package:{{project_name}}/core/services/session/jwt_token_storage.dart';
import 'package:{{project_name}}/core/services/storage/storage_service.dart';
import 'package:{{project_name}}/utils/constants/auth_constants.dart';

/// What a reinstall on iOS leaves behind: the keychain (the token) outlives
/// the app, its preferences (the account) do not. The app used to read that
/// as «signed in» with no user, and the first refresh ended a session nobody
/// had started.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The token as `JwtTokenStorage` stores it, valid for another hour.
  String storedToken() => jsonEncode(<String, Object?>{
    'accessToken': 'opaque-access-token',
    'tokenType': 'bearer',
    'refreshToken': 'opaque-refresh-token',
    'expiresIn': null,
    AuthTokenJsonFields.expiry: DateTime.now()
        .add(const Duration(hours: 1))
        .toIso8601String(),
  });

  /// `sharedOnly` keeps the secure area in the same preferences, so one map
  /// stands in for both the keychain and the preferences.
  Future<(AuthManager, StorageService)> startWith(
    Map<String, Object> saved,
  ) async {
    SharedPreferences.setMockInitialValues(saved);
    final storage = StorageService.sharedOnly(
      await SharedPreferences.getInstance(),
    );
    final manager = AuthManager(
      storage: storage,
      state: AuthStateNotifier(),
      tokenStorage: JwtTokenStorage(storage),
    );
    await manager.initialize();
    return (manager, storage);
  }

  test('a token with no account is dropped: nobody is signed in', () async {
    final (manager, storage) = await startWith(<String, Object>{
      AuthStorageKeys.jwtToken: storedToken(),
    });

    expect(manager.isAuthenticated, isFalse);
    expect(manager.currentUser, isNull);
    expect(manager.tokenStorage.cachedToken, isNull);
    expect(
      await storage.readString(
        AuthStorageKeys.jwtToken,
        area: StorageArea.secure,
      ),
      isNull,
      reason: 'the stale token must not come back on the next launch',
    );
    await manager.dispose();
  });

  test('a token WITH its account is a session, and is kept', () async {
    final (manager, _) = await startWith(<String, Object>{
      AuthStorageKeys.jwtToken: storedToken(),
      AuthStorageKeys.user: jsonEncode(<String, Object?>{
        'id': 'usr_001',
        'name': 'Sara',
      }),
    });
    // The status arrives through the token storage's stream.
    await pumpEventQueue();

    expect(manager.isAuthenticated, isTrue);
    expect(manager.currentUser?.id, 'usr_001');
    expect(manager.tokenStorage.cachedToken, isNotNull);
    await manager.dispose();
  });
}
