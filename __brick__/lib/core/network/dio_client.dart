import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dio_refresh_bot/dio_refresh_bot.dart';
import 'package:flutter/foundation.dart';

import '../../utils/helpers/app_strings.dart';
import '../../utils/helpers/colored_print.dart';
import '../../utils/helpers/jwt_token_utils.dart';
import '../error/app_exception.dart';
import '../network/api_config.dart';
import '../network/api_endpoints.dart';
import '../network/interceptors/custom_dio_interceptor.dart';
import '../network/interceptors/error_interceptor.dart';
import '../network/interceptors/localization_interceptor.dart';
import '../network/interceptors/memory_aware_interceptor.dart';
import '../network/interceptors/mock_interceptor.dart';
import '../network/offline/response_cache.dart';
import '../services/session/auth_manager.dart';
import '../services/session/auth_token_model.dart';
import '../services/session/jwt_token_storage.dart';

/// Builds the global [Dio] instance used by the app.
///
/// This function is intentionally pure: it does not know about GetIt or
/// Injectable. All collaborators (interceptors, auth, token storage) are
/// passed in from the composition root so that this file stays focused on
/// HTTP configuration.
///
/// High-level pipeline:
/// //! 0) Attach [MockInterceptor] so `--dart-define=USE_MOCK=true` serves
///     everything from `assets/mock/` without the rest of the stack knowing.
/// //! 1) Create [BaseOptions] (baseUrl, timeouts, default headers).
/// //! 2) Attach [MemoryAwareInterceptor] to guard against huge responses.
/// //! 3) Wire JWT token injection + refresh flow.
/// //! 4) Attach cross-cutting interceptors:
///     - [LocalizationInterceptor] → language / timezone headers.
///     - [CustomDioInterceptor] → pretty colored logging (debug only).
///     - [ErrorInterceptor] → map all errors to [AppException].
Dio createDioClient({
  required MockInterceptor mockInterceptor,
  required OfflineCacheInterceptor offlineCacheInterceptor,
  required MemoryAwareInterceptor memoryAwareInterceptor,
  required LocalizationInterceptor localizationInterceptor,
  required ErrorInterceptor errorInterceptor,
  required CustomDioInterceptor logInterceptor,
  required AuthManager authManager,
  required JwtTokenStorage tokenStorage,
}) {
  final baseUrl = ApiConfig.baseUrl;

  final options = BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    sendTimeout: const Duration(seconds: 30),
    followRedirects: true,
    maxRedirects: 3,
    headers: <String, Object?>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
    },
  );

  final dio = Dio(options);

  //! 0) Mock layer – FIRST, ahead of everything.
  //
  // It has to sit before the JWT flow: a fixture request must not trigger a
  // token refresh against a server that is not there. It resolves the request
  // outright when USE_MOCK is on, and is a no-op otherwise.
  dio.interceptors.add(mockInterceptor);

  //! 0b) Offline cache – right after the mock, and before the error mapper:
  //  errors pass every interceptor's `onError` in order, so this one can
  //  still answer a request the network could not, with the last good copy
  //  of a list, before `ErrorInterceptor` turns it into a failure.
  dio.interceptors.add(offlineCacheInterceptor);

  //! 1) Memory guard
  dio.interceptors.add(memoryAwareInterceptor);

  //! 2) JWT flow
  _configureJwtFlow(
    dio: dio,
    authManager: authManager,
    tokenStorage: tokenStorage,
    localizationInterceptor: localizationInterceptor,
    errorInterceptor: errorInterceptor,
    logInterceptor: logInterceptor,
  );

  //! 3) Cross-cutting interceptors (order matters)
  dio.interceptors.addAll(<Interceptor>[
    localizationInterceptor,
    if (kDebugMode) logInterceptor,
    errorInterceptor,
  ]);

  printC('[DioClient] Created JWT Dio, baseUrl: $baseUrl');

  return dio;
}

/// Configures JWT-based authentication and automatic token refresh.
///
/// This wiring is kept in a separate helper so it is easy to spot all
/// auth-related interceptors in one place.
///
/// Responsibilities:
/// //! Attach a separate `tokenDio` for the refresh call, so the refresh is
///     not itself intercepted by the refresh interceptor.
/// //! Use [RefreshTokenInterceptor] from dio_refresh_bot to:
///     - Decide *when* to refresh via [shouldRefreshToken].
///     - Attach the `Authorization` header via [tokenHeaderBuilder].
///     - Call the backend refresh endpoint and persist new tokens.
void _configureJwtFlow({
  required Dio dio,
  required AuthManager authManager,
  required JwtTokenStorage tokenStorage,
  required LocalizationInterceptor localizationInterceptor,
  required ErrorInterceptor errorInterceptor,
  required CustomDioInterceptor logInterceptor,
}) {
  // dio_refresh_bot also RETRIES the original request through this instance
  // once a refresh succeeds, so it needs the interceptors that request would
  // have met after this one: without them the retry went out without the
  // `lang` / `X-TimeZoneId` headers, and its failure reached the screen as an
  // unmapped DioException («Unknown error») instead of an `AppException`.
  // Not the refresh interceptor itself (recursion), not the mock layer (a
  // mocked request never reaches the refresh interceptor).
  final tokenDio = Dio(
    dio.options.copyWith(
      headers: Map<String, dynamic>.of(dio.options.headers),
    ),
  )
    ..interceptors.addAll(<Interceptor>[
      localizationInterceptor,
      if (kDebugMode) logInterceptor,
      errorInterceptor,
    ]);

  // Attach RefreshTokenInterceptor from dio_refresh_bot.
  dio.interceptors.add(
    RefreshTokenInterceptor<AuthTokenModel>(
      tokenStorage: tokenStorage,
      tokenDio: tokenDio,
      debugLog: kDebugMode,
      // Decide when we should refresh the token.
      tokenProtocol: TokenProtocol(
        shouldRefresh: (response, token) {
          final should = shouldRefreshToken(
            isAuthenticated: authManager.isAuthenticated,
            hasServer: ApiConfig.baseUrl.isNotEmpty,
            token: token,
            expiry: tokenStorage.cachedExpiry,
            statusCode: response?.statusCode,
          );
          if (should) {
            printC(
              '[DioClient] shouldRefresh=true '
              '(expiry=${tokenStorage.cachedExpiry}, '
              'status=${response?.statusCode})',
            );
          }
          return should;
        },
      ),
      // Build Authorization header for every request when a token exists.
      tokenHeaderBuilder: (token) {
        final raw = token.accessToken;
        final preview = raw.length > 10 ? '${raw.substring(0, 10)}...' : raw;
        printG('[DioClient] Attaching Authorization: Bearer $preview');
        return <String, String>{'Authorization': 'Bearer $raw'};
      },
      // Handle revoked/invalid refresh token.
      //
      // Not `logout()`: the reader did not ask to leave. The session ends,
      // they keep browsing as a guest, and a banner says why
      onRevoked: (dioError) {
        printR(
          '[DioClient] Token revoked, ending the session. '
          'reason=${dioError.message}',
        );
        unawaited(authManager.expireSession());
        return null;
      },
      // Actual refresh call.
      refreshToken: (token, tokenDio) async {
        try {
          printC('[DioClient] Attempting token refresh');

          final user = authManager.currentUser;
          if (user?.id == null || !authManager.isAuthenticated) {
            printY(
              '[DioClient] No user ID or not authenticated for token refresh',
            );
            await authManager.expireSession();
            throw Exception('Not authenticated for token refresh');
          }

          if (ApiEndpoints.refreshToken.isEmpty) {
            throw Exception('ApiEndpoints.refreshToken is not configured');
          }

          final response = await tokenDio.post<dynamic>(
            ApiEndpoints.refreshToken,
            data: <String, Object?>{
              'userId': user!.id,
              'refreshToken': token.refreshToken,
            },
          );

          final data = response.data;
          if (data is! Map<String, dynamic>) {
            throw Exception('Unexpected refresh response shape: $data');
          }

          final fromApi = AuthTokenModel.fromMap(data);
          final newToken = AuthTokenModel(
            accessToken: fromApi.accessToken,
            refreshToken: fromApi.refreshToken ?? token.refreshToken,
            expiresIn: fromApi.expiresIn,
          );

          await tokenStorage.write(newToken);

          printG('[DioClient] Token refresh successful');
          return newToken;
        } catch (e) {
          printR('[DioClient] Token refresh failed: $e');
          await authManager.expireSession();
          // An `AppException`, so the request that needed the refresh fails
          // with words the reader can act on, not «Unknown error».
          throw AppException.known(AppStrings.authSessionExpired, cause: e);
        }
      },
    ),
  );
}

/// Whether the access token should be refreshed before (or after) a request.
///
/// - Nobody signed in, or no token: never.
/// - No server to refresh against (`ApiConfig.baseUrl` empty — the demo
///   session): never. A refresh there can only fail, and failing ends the
///   session.
/// - The server answered 401: yes.
/// - The token expires within five minutes ([isTokenExpiring] on the
///   expiry `JwtTokenStorage` stored with it): yes.
///
/// The expiry is the stored one, not decoded from the token here: an opaque
/// (non-JWT) token cannot be decoded, and treating that as «expired»
/// refreshed it before every request.
@visibleForTesting
bool shouldRefreshToken({
  required bool isAuthenticated,
  required bool hasServer,
  required AuthToken? token,
  required DateTime? expiry,
  required int? statusCode,
  DateTime? now,
}) {
  if (!isAuthenticated || !hasServer) return false;
  if (token == null || token.accessToken.isEmpty) return false;
  return statusCode == 401 || isTokenExpiring(expiry, now: now);
}
