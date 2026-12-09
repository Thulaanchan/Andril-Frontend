import 'package:flutter/foundation.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import '../../domain/entities/hobbies_media.dart';
import '../../domain/exceptions/hobbies_gallery_access_denied_exception.dart';
import 'hobbies_gallery_data_source.dart';

/// HTTP-backed [HobbiesGalleryDataSource] communicating with `/api/v1/hobbies/gallery`.
///
/// Enforces fail-closed [HobbiesGalleryAccessDeniedException] on missing session,
/// inactive Hobbies authority, or 401/403 responses.
class HttpHobbiesGalleryDataSource implements HobbiesGalleryDataSource {
  HttpHobbiesGalleryDataSource({
    required SessionController sessionController,
    required AndrilApiClient apiClient,
  }) : _owner = sessionController.backendSession,
       _sessionController = sessionController,
       _apiClient = apiClient;

  final BackendSession? _owner;
  final SessionController _sessionController;

  Listenable get changes => _sessionController;
  bool get isCurrent =>
      _owner != null &&
      _sessionController.backendSession == _owner &&
      _sessionController.activeModule == 'hobbies' &&
      _sessionController.isModuleHomeAuthorized('hobbies');
  final AndrilApiClient _apiClient;

  BackendSession _requireAuthorizedSession() {
    final session = _sessionController.backendSession;
    if (!isCurrent ||
        session == null ||
        _sessionController.phase != SessionPhase.signedIn ||
        _sessionController.activeModule != 'hobbies' ||
        !_sessionController.isModuleHomeAuthorized('hobbies')) {
      throw const HobbiesGalleryAccessDeniedException();
    }
    return session;
  }

  @override
  Future<List<HobbiesMedia>> getGalleryMedia() async {
    final session = _requireAuthorizedSession();
    try {
      final items = await _apiClient.listHobbiesGalleryPhotos(session);
      return items.map(_mapPhoto).toList(growable: false);
    } on HandoffFailure catch (e) {
      if (_isAccessDenied(e.issue)) {
        throw const HobbiesGalleryAccessDeniedException();
      }
      rethrow;
    }
  }

  Future<String> uploadPhoto(
    Uint8List bytes,
    String operationId, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final session = _requireAuthorizedSession();
    try {
      return await _apiClient.uploadHobbiesGalleryPhoto(
        session,
        jpeg: bytes,
        operationId: operationId,
        onSendProgress: onProgress,
      );
    } on HandoffFailure catch (e) {
      if (_isAccessDenied(e.issue))
        throw const HobbiesGalleryAccessDeniedException();
      rethrow;
    }
  }

  Future<HobbiesGalleryAccessGrant> getAccessGrant(String mediaId) async {
    final session = _requireAuthorizedSession();
    try {
      final raw = await _apiClient.getHobbiesGalleryMediaAccess(
        session,
        mediaId,
      );
      final url = raw['signedUrl'];
      final uri = url is String ? Uri.tryParse(url) : null;
      final expiry = raw['expiresAtUtc'] is String
          ? DateTime.tryParse(raw['expiresAtUtc'] as String)
          : null;
      if (raw['mediaId'] != mediaId ||
          uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment ||
          expiry == null ||
          !expiry.isUtc ||
          !expiry.isAfter(DateTime.now().toUtc())) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      return HobbiesGalleryAccessGrant(uri.toString(), expiry);
    } on HandoffFailure catch (e) {
      if (_isAccessDenied(e.issue))
        throw const HobbiesGalleryAccessDeniedException();
      rethrow;
    }
  }

  /// Fetches a short-lived signed media URL for [mediaId].
  Future<String?> getSignedAccessUrl(String mediaId) async {
    final session = _requireAuthorizedSession();
    try {
      final payload = await _apiClient.getHobbiesGalleryMediaAccess(
        session,
        mediaId,
      );
      final url = payload['signedUrl'];
      return url is String && url.isNotEmpty ? url : null;
    } on HandoffFailure catch (e) {
      if (_isAccessDenied(e.issue)) {
        throw const HobbiesGalleryAccessDeniedException();
      }
      rethrow;
    }
  }

  /// Updates the title of an owned gallery item.
  Future<void> updateTitle(String mediaId, String title) async {
    final session = _requireAuthorizedSession();
    try {
      await _apiClient.updateHobbiesGalleryPhotoTitle(
        session,
        mediaId,
        title: title,
      );
    } on HandoffFailure catch (e) {
      if (_isAccessDenied(e.issue)) {
        throw const HobbiesGalleryAccessDeniedException();
      }
      rethrow;
    }
  }

  /// Marks an owned gallery item as the gallery cover.
  Future<void> selectCover(String mediaId) async {
    final session = _requireAuthorizedSession();
    try {
      await _apiClient.selectHobbiesGalleryCover(session, mediaId);
    } on HandoffFailure catch (e) {
      if (_isAccessDenied(e.issue)) {
        throw const HobbiesGalleryAccessDeniedException();
      }
      rethrow;
    }
  }

  /// Logically deletes an owned gallery item.
  Future<void> deleteMedia(String mediaId) async {
    final session = _requireAuthorizedSession();
    try {
      await _apiClient.deleteHobbiesGalleryPhoto(session, mediaId);
    } on HandoffFailure catch (e) {
      if (_isAccessDenied(e.issue)) {
        throw const HobbiesGalleryAccessDeniedException();
      }
      rethrow;
    }
  }

  static bool _isAccessDenied(HandoffIssue issue) =>
      issue == HandoffIssue.forbidden ||
      issue == HandoffIssue.reauthenticationRequired ||
      issue == HandoffIssue.verificationRequired;

  static HobbiesMedia _mapPhoto(Map<String, Object?> raw) {
    if (raw['id'] is! String ||
        raw['title'] is! String ||
        raw['category'] is! String ||
        raw['mediaType'] is! String ||
        raw['isPrivate'] is! bool ||
        raw['isCover'] is! bool ||
        raw['createdAtUtc'] is! String ||
        DateTime.tryParse(raw['createdAtUtc'] as String)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final id = raw['id']?.toString() ?? '';
    final title = raw['title']?.toString() ?? '';
    final description = raw['description']?.toString();
    final category = raw['category']?.toString();
    final createdAtRaw = raw['createdAtUtc']?.toString();
    final createdAt = createdAtRaw == null
        ? null
        : DateTime.tryParse(createdAtRaw);
    return HobbiesMedia(
      id: id,
      title: title,
      caption: (description != null && description.isNotEmpty)
          ? description
          : null,
      hobbyTag: (category != null && category.isNotEmpty) ? category : null,
      createdAt: createdAt,
      isPrivate: raw['isPrivate'] == true,
      isCover: raw['isCover'] == true,
      mediaType: raw['mediaType'] as String?,
    );
  }
}

/// Short-lived owner grant; never retained in Gallery metadata or diagnostics.
class HobbiesGalleryAccessGrant {
  const HobbiesGalleryAccessGrant(this.url, this.expiresAtUtc);
  final String url;
  final DateTime expiresAtUtc;
  @override
  String toString() => 'HobbiesGalleryAccessGrant(redacted)';
}
