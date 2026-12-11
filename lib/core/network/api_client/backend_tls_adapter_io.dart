import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../../constants/app_config.dart';

/// Development-only trusted CA for approved LAN HTTPS backends (AND-01).
SecurityContext? createTrustedBackendSecurityContext(AppConfig config) {
  final encoded = config.localBackendCaPemBase64;
  if (encoded == null) return null;
  try {
    final certificate = base64Decode(encoded);
    return SecurityContext(withTrustedRoots: true)
      ..setTrustedCertificatesBytes(certificate);
  } catch (_) {
    throw const ConfigurationException();
  }
}

HttpClientAdapter createBackendAdapter(
  AppConfig config,
  HttpClientAdapter defaultAdapter,
) {
  final context = createTrustedBackendSecurityContext(config);
  if (context == null) return defaultAdapter;
  return IOHttpClientAdapter(createHttpClient: () => HttpClient(context: context));
}
