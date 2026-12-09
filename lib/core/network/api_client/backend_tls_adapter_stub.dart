import 'package:dio/dio.dart';

import '../../constants/app_config.dart';

HttpClientAdapter createBackendAdapter(
  AppConfig config,
  HttpClientAdapter defaultAdapter,
) {
  if (config.localBackendCaPemBase64 != null) {
    throw const ConfigurationException();
  }
  return defaultAdapter;
}
