import 'package:flutter/foundation.dart';

/// Rendering provider modes supported by Andril Map (HOB-02).
enum HobbiesMapProviderMode { fallbackVector, mapboxLive }

/// Honest runtime verification status for Mapbox SDK integration.
enum HobbiesMapboxRuntimeStatus {
  mapboxRuntimeVerified('MAPBOX RUNTIME VERIFIED'),
  mapboxConfiguredNotVerified('MAPBOX CONFIGURED / NOT VERIFIED'),
  mockFallback('MOCK FALLBACK'),
  blocked('BLOCKED');

  final String badgeLabel;
  const HobbiesMapboxRuntimeStatus(this.badgeLabel);
}

/// Safe build-time Mapbox configuration reader.
///
/// Security Invariants:
/// - Privileged secret tokens (`sk.*`) are unconditionally rejected.
/// - Only public read-only tokens (`pk.*`) supplied via `--dart-define=MAPBOX_ACCESS_TOKEN=...`
///   are accepted.
/// - Error messages are sanitized to redact any `pk.*` or `sk.*` token values.
@immutable
class HobbiesMapboxConfig {
  final String accessToken;
  final String styleUri;
  final bool isSdkLinked;

  const HobbiesMapboxConfig({
    this.accessToken = '',
    this.styleUri = 'mapbox://styles/mapbox/outdoors-v12',
    this.isSdkLinked = true,
  });

  factory HobbiesMapboxConfig.fromEnvironment({
    bool isSdkLinked = true,
    String styleUri = 'mapbox://styles/mapbox/outdoors-v12',
  }) {
    const String primary = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');
    const String secondary = String.fromEnvironment('ACCESS_TOKEN');
    final String resolved =
        primary.trim().isNotEmpty ? primary.trim() : secondary.trim();
    return HobbiesMapboxConfig(
      accessToken: resolved,
      styleUri: styleUri,
      isSdkLinked: isSdkLinked,
    );
  }

  bool get hasConfiguredToken => accessToken.trim().isNotEmpty;

  /// Rejects secret Mapbox tokens (`sk.*`) unconditionally.
  bool get isSecretTokenRejected => accessToken.trim().startsWith('sk.');

  /// Client builds require a non-empty public `pk.*` token.
  bool get hasValidPublicToken =>
      hasConfiguredToken &&
      !isSecretTokenRejected &&
      accessToken.trim().startsWith('pk.');

  HobbiesMapProviderMode get resolvedProviderMode =>
      (isSdkLinked && hasValidPublicToken)
          ? HobbiesMapProviderMode.mapboxLive
          : HobbiesMapProviderMode.fallbackVector;

  HobbiesMapboxRuntimeStatus get initialRuntimeStatus {
    if (isSecretTokenRejected) {
      return HobbiesMapboxRuntimeStatus.blocked;
    }
    if (!isSdkLinked || !hasValidPublicToken) {
      return HobbiesMapboxRuntimeStatus.mockFallback;
    }
    return HobbiesMapboxRuntimeStatus.mapboxConfiguredNotVerified;
  }

  String get readinessReason {
    if (isSecretTokenRejected) {
      return 'BLOCKED: Secret sk.* Mapbox token rejected. Client builds require a public pk.* token.';
    }
    if (!isSdkLinked) {
      return 'mapbox_maps_flutter SDK is not linked on this target.';
    }
    if (!hasConfiguredToken) {
      return 'MAPBOX TOKEN REQUIRED: Live Mapbox tiles require --dart-define=MAPBOX_ACCESS_TOKEN=pk.<public_token>.';
    }
    if (!hasValidPublicToken) {
      return 'BLOCKED: Invalid Mapbox token format (expected public pk.* token).';
    }
    return 'Mapbox public token configured; awaiting live tile runtime verification.';
  }

  /// Redacts any Mapbox token substrings from diagnostic error strings.
  static String sanitizeMapErrorMessage(String rawMessage) {
    final String redacted = rawMessage.replaceAll(
      RegExp(r'(pk|sk)\.[A-Za-z0-9._-]+'),
      '[REDACTED_MAPBOX_TOKEN]',
    );
    final String lower = redacted.toLowerCase();
    if (lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('unauthorized') ||
        lower.contains('forbidden')) {
      return 'Mapbox authorization rejected (401/403). Verify public pk.* token scopes.';
    }
    if (lower.contains('socket') ||
        lower.contains('network') ||
        lower.contains('host lookup')) {
      return 'Map tiles temporarily unavailable due to network connectivity.';
    }
    return redacted;
  }
}
