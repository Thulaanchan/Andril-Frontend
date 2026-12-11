import 'package:dio/dio.dart';

import '../../constants/app_config.dart';

Object? createTrustedBackendSecurityContext(AppConfig config) {
  if (config.localBackendCaPemBase64 != null) {
    throw const ConfigurationException();
  }
  return null;
}

HttpClientAdapter createBackendAdapter(
  AppConfig config,
  HttpClientAdapter defaultAdapter,
) {
  if (config.localBackendCaPemBase64 != null) {
    throw const ConfigurationException();
  }
  return defaultAdapter;
}
