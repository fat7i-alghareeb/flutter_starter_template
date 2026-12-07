import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:{{project_name}}/core/network/dio_client.dart';
import 'package:{{project_name}}/core/services/session/auth_token_model.dart';
import 'package:{{project_name}}/core/services/session/jwt_token_storage.dart';
import 'package:{{project_name}}/core/services/storage/storage_service.dart';
import 'package:{{project_name}}/utils/helpers/jwt_token_utils.dart';

/// When the app refreshes its access token. The rule used to decode the token
/// on every request and call anything it could not decode «expired», so a
/// backend with opaque (non-JWT) tokens — and the demo session — refreshed
/// before every single request.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.utc(2026, 1, 1, 12);
  const opaque = AuthTokenModel(
    accessToken: 'opaque-access-token',
    refreshToken: 'opaque-refresh-token',
  );

  /// An unsigned JWT whose `exp` is [expiry]: enough for the decoder.
  String jwtExpiringAt(DateTime expiry) {
    String part(Map<String, Object> json) =>
        base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    final exp = expiry.millisecondsSinceEpoch ~/ 1000;
    return '${part({'alg': 'none'})}.${part({'exp': exp})}.signature';
  }

  Future<JwtTokenStorage> storage() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    return JwtTokenStorage(
      StorageService.sharedOnly(await SharedPreferences.getInstance()),
    );
  }

  group('isTokenExpiring', () {
    test('no expiry is not expiring: a 401 still refreshes', () {
      expect(isTokenExpiring(null, now: now), isFalse);
    });

    test('an hour left is not expiring', () {
      expect(
        isTokenExpiring(now.add(const Duration(hours: 1)), now: now),
        isFalse,
      );
    });

    test('inside the five-minute window, or past, is expiring', () {
      expect(
        isTokenExpiring(now.add(const Duration(minutes: 4)), now: now),
        isTrue,
      );
      expect(
        isTokenExpiring(now.subtract(const Duration(minutes: 1)), now: now),
        isTrue,
      );
    });
  });

  group('shouldRefreshToken', () {
    bool decide({
      bool isAuthenticated = true,
      bool hasServer = true,
      AuthTokenModel? token = opaque,
      Duration? left = const Duration(hours: 1),
      int? statusCode,
    }) {
      return shouldRefreshToken(
        isAuthenticated: isAuthenticated,
        hasServer: hasServer,
        token: token,
        expiry: left == null ? null : now.add(left),
        statusCode: statusCode,
        now: now,
      );
    }

    test('an opaque token with time left is NOT refreshed', () {
      // The regression: this was `true` on every request.
      expect(decide(), isFalse);
    });

    test('a 401 refreshes, whatever the expiry says', () {
      expect(decide(statusCode: 401), isTrue);
    });

    test('a token about to expire refreshes before the request', () {
      expect(decide(left: const Duration(minutes: 2)), isTrue);
    });

    test('never with nobody signed in, no token or no server', () {
      expect(decide(isAuthenticated: false, statusCode: 401), isFalse);
      expect(decide(token: null, statusCode: 401), isFalse);
      expect(
        decide(token: const AuthTokenModel(accessToken: ''), statusCode: 401),
        isFalse,
      );
      // The demo session: no base URL, nothing to refresh against.
      expect(
        decide(hasServer: false, left: const Duration(minutes: -1)),
        isFalse,
      );
    });
  });

  group('JwtTokenStorage.cachedExpiry', () {
    test('a JWT expires at its own `exp`', () async {
      final expiry = DateTime.now().add(const Duration(hours: 2));
      final tokens = await storage();
      await tokens.write(AuthTokenModel(accessToken: jwtExpiringAt(expiry)));

      final stored = tokens.cachedExpiry!;
      expect(
        stored.difference(expiry).inSeconds.abs(),
        lessThanOrEqualTo(1),
      );
    });

    test('an opaque token expires after the server\'s expiresIn', () async {
      final tokens = await storage();
      final before = DateTime.now();
      await tokens.write(
        const AuthTokenModel(accessToken: 'opaque', expiresIn: 600),
      );

      final left = tokens.cachedExpiry!.difference(before);
      expect(left.inSeconds, inInclusiveRange(599, 601));
    });

    test('an opaque token with no expiresIn gets an hour', () async {
      final tokens = await storage();
      final before = DateTime.now();
      await tokens.write(const AuthTokenModel(accessToken: 'opaque'));

      final left = tokens.cachedExpiry!.difference(before);
      expect(left.inMinutes, inInclusiveRange(59, 60));
      expect(isTokenExpiring(tokens.cachedExpiry), isFalse);
    });

    test('clearing the token clears its expiry', () async {
      final tokens = await storage();
      await tokens.write(const AuthTokenModel(accessToken: 'opaque'));
      await tokens.write(null);

      expect(tokens.cachedExpiry, isNull);
    });
  });
}
