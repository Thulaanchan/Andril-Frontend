import 'package:flutter/foundation.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:dio/dio.dart';

import '../../domain/notification.dart';
import '../../domain/notification_repository.dart';
import '../../domain/notification_request_context.dart';
import '../models/notification_dto.dart';

class NotificationChannelPreferences {
  const NotificationChannelPreferences({
    required this.inAppEnabled,
    required this.pushEnabled,
    required this.emailEnabled,
  });

  final bool inAppEnabled;
  final bool pushEnabled;
  final bool emailEnabled;
}

class NotificationsHttpRepository implements NotificationRepository {
  NotificationsHttpRepository({
    required SessionController sessionController,
    required AndrilApiClient apiClient,
  })  : _session = sessionController,
        _api = apiClient,
        _ownsApi = false;

  NotificationsHttpRepository.configured({
    required SessionController sessionController,
    required AppConfig? config,
    HttpClientAdapter? adapter,
  })  : _session = sessionController,
        _api = _createClient(config, sessionController, adapter),
        _ownsApi = true;

  final SessionController _session;
  final AndrilApiClient? _api;
  final bool _ownsApi;

  static AndrilApiClient? _createClient(AppConfig? config,
      SessionController session, HttpClientAdapter? adapter) {
    if (config == null) return null;
    try {
      return AndrilApiClient(config, session, adapter: adapter);
    } on ConfigurationException {
      return null;
    }
  }

  @override
  Future<List<Notification>> listNotifications({
    required NotificationRequestContext context,
    required int maxItems,
  }) async {
    if (maxItems < 1 || maxItems > 100) {
      throw const NotificationRepositoryFailure(
          NotificationFailureKind.invalidRequest);
    }
    final api = _ready(context);
    try {
      final response = await api.listNotifications(
        module: _wire(context.module),
        maxItems: maxItems,
        session: context.session,
      );
      _stillCurrent(context);
      if (response is! List) _malformed();
      // The backend contract also returns [] for denied/unavailable recipient
      // scope, so an empty array cannot safely prove an empty inbox.
      if (response.isEmpty) {
        throw const NotificationRepositoryFailure(
            NotificationFailureKind.unavailable);
      }
      return List.unmodifiable(response.map(_decodeOne));
    } on HandoffFailure catch (error) {
      throw _mapFailure(error);
    } on FormatException {
      _malformed();
    }
  }

  @override
  Future<Notification> getNotification({
    required NotificationRequestContext context,
    required String notificationId,
  }) async {
    final api = _ready(context);
    try {
      final response = await api.getNotification(
        module: _wire(context.module),
        notificationId: notificationId,
        session: context.session,
      );
      _stillCurrent(context);
      return _decodeOne(response);
    } on HandoffFailure catch (error) {
      throw _mapFailure(error);
    } on FormatException {
      _malformed();
    }
  }

  @override
  Future<void> markNotificationRead({
    required NotificationRequestContext context,
    required String notificationId,
  }) async {
    final api = _ready(context);
    try {
      await api.markNotificationRead(
        module: _wire(context.module),
        notificationId: notificationId,
        session: context.session,
      );
      _stillCurrent(context);
    } on HandoffFailure catch (error) {
      throw _mapFailure(error);
    }
  }

  Future<String> registerDeviceToken({
    required NotificationRequestContext context,
    required String deviceRegistrationId,
    required String providerToken,
    required VoidCallback authorizeAccess,
  }) async {
    final api = _ready(context);
    try {
      final result = await api.registerNotificationDeviceToken(
        context.session,
        module: _wire(context.module),
        deviceRegistrationId: deviceRegistrationId,
        providerToken: providerToken,
        authorizeAccess: authorizeAccess,
      );
      _stillCurrent(context);
      return result['deviceRegistrationId'] as String;
    } on HandoffFailure catch (error) {
      throw _mapFailure(error);
    }
  }

  Future<void> revokeDeviceToken({
    required NotificationRequestContext context,
    required String registrationId,
    required VoidCallback authorizeAccess,
  }) async {
    final api = _ready(context);
    try {
      await api.revokeNotificationDeviceToken(
        context.session,
        module: _wire(context.module),
        registrationId: registrationId,
        authorizeAccess: authorizeAccess,
      );
      _stillCurrent(context);
    } on HandoffFailure catch (error) {
      throw _mapFailure(error);
    }
  }

  Future<NotificationChannelPreferences> getChannelPreferences({
    required NotificationRequestContext context,
    required VoidCallback authorizeAccess,
  }) async {
    final api = _ready(context);
    try {
      final raw = await api.getNotificationChannelPreferences(
        context.session,
        module: _wire(context.module),
        authorizeAccess: authorizeAccess,
      );
      _stillCurrent(context);
      return NotificationChannelPreferences(
        inAppEnabled: raw['inAppEnabled'] as bool,
        pushEnabled: raw['pushEnabled'] as bool,
        emailEnabled: raw['emailEnabled'] as bool,
      );
    } on HandoffFailure catch (error) {
      throw _mapFailure(error);
    }
  }

  Future<void> setChannelPreferences({
    required NotificationRequestContext context,
    required NotificationChannelPreferences preferences,
    required VoidCallback authorizeAccess,
  }) async {
    final api = _ready(context);
    try {
      await api.setNotificationChannelPreferences(
        context.session,
        module: _wire(context.module),
        inAppEnabled: preferences.inAppEnabled,
        pushEnabled: preferences.pushEnabled,
        emailEnabled: preferences.emailEnabled,
        authorizeAccess: authorizeAccess,
      );
      _stillCurrent(context);
    } on HandoffFailure catch (error) {
      throw _mapFailure(error);
    }
  }

  AndrilApiClient _ready(NotificationRequestContext context) {
    if (_session.backendSession != context.session) {
      throw const NotificationRepositoryFailure(
          NotificationFailureKind.unauthorized);
    }
    final api = _api;
    if (api == null) {
      throw const NotificationRepositoryFailure(
          NotificationFailureKind.unavailable);
    }
    return api;
  }

  void _stillCurrent(NotificationRequestContext context) {
    if (_session.backendSession != context.session) {
      throw const NotificationRepositoryFailure(
          NotificationFailureKind.unauthorized);
    }
  }

  static Notification _decodeOne(Object? value) =>
      NotificationDto.fromJson(value).value;

  static NotificationModuleWireValue _wire(NotificationModule module) =>
      switch (module) {
        NotificationModule.learning => NotificationModuleWireValue.learning,
        NotificationModule.hobbies => NotificationModuleWireValue.hobbies,
        NotificationModule.social => NotificationModuleWireValue.social,
      };

  static Never _malformed() => throw const NotificationRepositoryFailure(
      NotificationFailureKind.malformedResponse);

  static NotificationRepositoryFailure _mapFailure(HandoffFailure error) {
    if (error.issue == HandoffIssue.forbidden) {
      return NotificationRepositoryFailure(NotificationFailureKind.denied,
          statusCode: error.statusCode);
    }
    if (error.issue == HandoffIssue.reauthenticationRequired ||
        error.issue == HandoffIssue.sessionChanged) {
      return NotificationRepositoryFailure(NotificationFailureKind.unauthorized,
          statusCode: error.statusCode);
    }
    if (error.issue == HandoffIssue.invalidResponse) {
      return NotificationRepositoryFailure(
          NotificationFailureKind.malformedResponse,
          statusCode: error.statusCode);
    }
    if (error.statusCode == 404) {
      return NotificationRepositoryFailure(NotificationFailureKind.unavailable,
          statusCode: error.statusCode);
    }
    if (error.issue == HandoffIssue.badRequest) {
      return NotificationRepositoryFailure(
          NotificationFailureKind.invalidRequest,
          statusCode: error.statusCode);
    }
    return NotificationRepositoryFailure(
        error.statusCode == null
            ? NotificationFailureKind.network
            : NotificationFailureKind.unavailable,
        statusCode: error.statusCode);
  }

  void close() {
    if (_ownsApi) _api?.close();
  }
}
