import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../../../../features/common/groups/data/repositories/hobbies_shared_groups_repository.dart';
import '../../../../features/hobbies/andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import '../../../../features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import '../../../../features/hobbies/gallery/data/datasources/http_hobbies_gallery_data_source.dart';
import '../../../../features/hobbies/gallery/data/repositories/hobbies_gallery_repository_impl.dart';
import '../../../../features/hobbies/gallery/domain/usecases/get_hobbies_gallery_media_usecase.dart';
import '../../../../features/hobbies/gallery/presentation/viewmodels/hobbies_gallery_viewmodel.dart';
import '../../../../features/hobbies/profile/domain/entities/hobbies_profile.dart';
import '../../../../features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import '../../../../features/hobbies/gallery/data/datasources/hobbies_gallery_api_data_source.dart';
import '../../../../features/hobbies/gallery/data/repositories/hobbies_gallery_repository_impl.dart';
import '../../../../features/hobbies/gallery/domain/usecases/get_hobbies_gallery_media_usecase.dart';
import '../../../../features/hobbies/gallery/presentation/viewmodels/hobbies_gallery_viewmodel.dart';
import '../../../../shared_core/account/data/module_profile_binding.dart';

/// Scoped dependency container for the Hobbies module.
/// Reuses canonical [SessionController], [AndrilApiClient], and [ModuleProfileBinding].
class HobbiesDependenciesScope {
  HobbiesDependenciesScope({
    required SessionController sessionController,
    required AndrilApiClient apiClient,
    required this.hobbiesProfileBinding,
  })  : _sessionController = sessionController,
        _apiClient = apiClient {
    if (hobbiesProfileBinding.module != 'hobbies') {
      throw ArgumentError('Expected hobbies profile binding.');
    }
    _unregisterSessionClearer =
        _sessionController.registerPrivateStateClearer(dispose);
  }

  final SessionController _sessionController;
  final AndrilApiClient _apiClient;
  final ModuleProfileBinding hobbiesProfileBinding;

  VoidCallback? _unregisterSessionClearer;
  bool _isDisposed = false;
  List<HobbiesMapAttraction> _attractions = const [];

  bool get isDisposed => _isDisposed;
  SessionController get sessionController => _sessionController;
  AndrilApiClient get apiClient => _apiClient;

  HobbiesMapAttraction? attractionById(String id) {
    if (_isDisposed) return null;
    for (final place in _attractions) {
      if (place.id == id) return place;
    }
    return null;
  }

  Future<List<HobbiesMapAttraction>> loadAttractions() async {
    if (_isDisposed) throw const HandoffFailure(HandoffIssue.sessionChanged);
    _attractions = const [];
    final response =
        await _apiClient.readHobbiesAttractions(hobbiesProfileBinding.owner);
    if (_isDisposed || !hobbiesProfileBinding.isCurrent(_sessionController)) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    final parsed = response.map((raw) {
      if (raw is! Map<String, Object?> ||
          raw['attractionId'] is! String ||
          raw['name'] is! String ||
          (raw['name'] as String).trim().isEmpty ||
          raw['latitude'] is! num ||
          raw['longitude'] is! num) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      final lat = (raw['latitude'] as num).toDouble();
      final lng = (raw['longitude'] as num).toDouble();
      final id = raw['attractionId'] as String;
      if (!lat.isFinite ||
          !lng.isFinite ||
          lat.abs() > 90 ||
          lng.abs() > 180 ||
          !RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
              .hasMatch(id) ||
          id == '00000000-0000-0000-0000-000000000000') {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      return HobbiesMapAttraction(
          id: id,
          name: raw['name'] as String,
          category: 'Place',
          description: '',
          latitude: lat,
          longitude: lng);
    }).toList(growable: false);
    _attractions = List.unmodifiable(parsed);
    return _attractions;
  }

  HobbiesGalleryViewModel createGalleryViewModel() {
    if (_isDisposed) {
      throw StateError('HobbiesDependenciesScope has been disposed.');
    }
    return HobbiesGalleryViewModel(GetHobbiesGalleryMediaUseCase(
      HobbiesGalleryRepositoryImpl(HobbiesGalleryApiDataSource(
        _apiClient,
        hobbiesProfileBinding.owner,
      )),
    ));
  }

  HobbiesProfile get hobbiesProfile {
    if (_isDisposed) {
      throw StateError('HobbiesDependenciesScope has been disposed.');
    }
    return HobbiesProfile(
      hobbiesUserId: hobbiesProfileBinding.profileId,
      isHobbiesActivated: _sessionController.moduleHomeAuthorized,
      displayName: hobbiesProfileBinding.displayName.isEmpty
          ? null
          : hobbiesProfileBinding.displayName,
      interests: const <String>[],
      isDiscoverable: hobbiesProfileBinding.visibility == 'public',
    );
  }

  HobbiesGalleryViewModel createGalleryViewModel() {
    if (_isDisposed) {
      throw StateError('HobbiesDependenciesScope has been disposed.');
    }
    final dataSource = HttpHobbiesGalleryDataSource(
      sessionController: _sessionController,
      apiClient: _apiClient,
    );
    final repository = HobbiesGalleryRepositoryImpl(dataSource);
    return HobbiesGalleryViewModel(GetHobbiesGalleryMediaUseCase(repository));
  }

  HttpHobbiesCommunityRepository createCommunityRepository() {
    if (_isDisposed) {
      throw StateError('HobbiesDependenciesScope has been disposed.');
    }
    return HttpHobbiesCommunityRepository(
      sessionController: _sessionController,
      apiClient: _apiClient,
    );
  }

  HttpHobbiesMapFlightPointsRepository createMapFlightPointsRepository() {
    if (_isDisposed) {
      throw StateError('HobbiesDependenciesScope has been disposed.');
    }
    return HttpHobbiesMapFlightPointsRepository(
      sessionController: _sessionController,
      apiClient: _apiClient,
    );
  }

  HobbiesSharedGroupsRepository createSharedGroupsRepository() {
    if (_isDisposed) {
      throw StateError('HobbiesDependenciesScope has been disposed.');
    }
    return HobbiesSharedGroupsRepository(
      api: _apiClient,
      session: _sessionController,
      isAuthorized: () =>
          !_isDisposed &&
          _sessionController.activeModule == 'hobbies' &&
          _sessionController.isModuleHomeAuthorized('hobbies'),
    );
  }

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _attractions = const [];
    _unregisterSessionClearer?.call();
    _unregisterSessionClearer = null;
  }
}
