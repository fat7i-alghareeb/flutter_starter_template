// Token helpers used by the networking layer.
//
// Kept under `utils/helpers` so it can be reused by non-network code
// without depending directly on Dio types.

/// Whether a token that stops being valid at [expiry] should be refreshed
/// now: it has expired, or will within [buffer].
///
/// [expiry] is the one `JwtTokenStorage` keeps (`cachedExpiry`) — read from
/// the JWT's `exp`, else from the server's `expiresIn`, else one hour after
/// the token was stored. It is NOT decoded from the token here: a backend
/// that issues opaque tokens has nothing to decode, and treating every
/// undecodable token as expired refreshed it before every single request.
///
/// A null [expiry] (no token stored) is not «expiring»: the 401 path still
/// refreshes a token the server rejects.
bool isTokenExpiring(
  DateTime? expiry, {
  Duration buffer = const Duration(minutes: 5),
  DateTime? now,
}) {
  if (expiry == null) return false;
  return !(now ?? DateTime.now()).isBefore(expiry.subtract(buffer));
}
