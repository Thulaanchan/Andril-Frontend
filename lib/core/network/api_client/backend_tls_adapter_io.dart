import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../../constants/app_config.dart';

HttpClientAdapter createBackendAdapter(
  AppConfig config,
  HttpClientAdapter defaultAdapter,
) {
  final encoded = config.localBackendCaPemBase64;
  if (encoded == null) return defaultAdapter;

  try {
    final certificate = base64Decode(encoded);
    final context = SecurityContext(withTrustedRoots: true)
      ..setTrustedCertificatesBytes(certificate);
    return IOHttpClientAdapter(
      createHttpClient: () => HttpClient(context: context),
    );
  } catch (_) {
    throw const ConfigurationException();
  }
}
