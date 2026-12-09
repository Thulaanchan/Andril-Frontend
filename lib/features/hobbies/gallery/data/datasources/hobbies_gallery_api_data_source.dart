import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../domain/entities/hobbies_media.dart';
import '../../domain/exceptions/hobbies_gallery_access_denied_exception.dart';
import 'hobbies_gallery_data_source.dart';

/// Consumer of backend Develop GalleryPhotoDto / HobbiesGalleryListV1.
/// Metadata has no signed media URL: never synthesize a storage/public URL.
class HobbiesGalleryApiDataSource extends HobbiesGalleryDataSource {
  HobbiesGalleryApiDataSource(this._api, this._session);
  final AndrilApiClient _api;
  final BackendSession _session;

  @override
  Future<List<HobbiesMedia>> getGalleryMedia() async {
    try {
      final items = await _api.readHobbiesGallery(_session);
      return List.unmodifiable(items.map(decodeMetadata));
    } on HandoffFailure catch (failure) {
      if ({
        HandoffIssue.reauthenticationRequired,
        HandoffIssue.verificationRequired,
        HandoffIssue.forbidden,
        HandoffIssue.sessionChanged
      }.contains(failure.issue)) {
        throw const HobbiesGalleryAccessDeniedException();
      }
      rethrow;
    }
  }

  static HobbiesMedia decodeMetadata(Object? payload) {
    if (payload is! Map<String, Object?>) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    final id = payload['id'];
    final title = payload['title'];
    final description = payload['description'];
    final category = payload['category'];
    final mediaType = payload['mediaType'];
    final createdAt = payload['createdAtUtc'];
    final isPrivate = payload['isPrivate'];
    final isCover = payload['isCover'];
    final timestamp = createdAt is String ? DateTime.tryParse(createdAt) : null;
    if (id is! String ||
        !RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
            .hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000' ||
        title is! String ||
        title.trim().isEmpty ||
        (description != null && description is! String) ||
        category is! String ||
        mediaType is! String ||
        timestamp == null ||
        isPrivate is! bool ||
        isCover is! bool) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return HobbiesMedia(
        id: id,
        title: title,
        caption: description as String?,
        hobbyTag: category,
        createdAt: timestamp,
        isPrivate: isPrivate,
        isCover: isCover,
        mediaType: mediaType);
  }
}
