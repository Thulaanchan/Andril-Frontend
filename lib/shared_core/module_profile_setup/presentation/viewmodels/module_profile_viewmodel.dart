import 'dart:async';
import 'dart:io';
import '../../../../core/security/session/session_controller.dart';
import '../../domain/models/profile_setup_access.dart';
import 'package:flutter/widgets.dart';
import '../../data/repositories/unconfigured_module_profile_repository.dart';
import '../../data/services/profile_photo_picker_service_impl.dart';
import '../../data/services/profile_photo_processor_service_impl.dart';
import '../../domain/models/display_name_availability_state.dart';
import '../../domain/models/module_profile_draft.dart';
import '../../domain/models/photo_source.dart';
import '../../domain/models/processed_photo.dart';
import '../../domain/models/profile_creation_config.dart';
import '../../domain/models/profile_submission_result.dart';
import '../../domain/repositories/module_profile_repository.dart';
import '../../domain/services/profile_photo_picker_service.dart';
import '../../domain/services/profile_photo_processor_service.dart';
import '../widgets/photo_crop_screen.dart';
import '../widgets/photo_source_bottom_sheet.dart';

/// Presentation ViewModel for module profile creation (Screens 12, 14, and 16).
///
/// Follows Clean Architecture and MVVM:
/// - Enforces module identity privacy: no cross-module copying, scoped per instance.
/// - Validates required display name (trimmed, non-empty).
/// - Enforces 100-character UI presentation limit for About Me.
/// - Enforces photo requirement for Social.
/// - Manages main profile photo (1:1 square crop, <= 5 MB, metadata stripped).
/// - Manages up to 3 optional additional photos (aspect-ratio preserved, <= 5 MB, metadata stripped).
/// - Stale asynchronous operation rejection via operation generation counters.
/// - Preserves existing valid photos on cancellation or validation failure.
/// - Prevents duplicate submissions while an asynchronous operation is in flight.
/// - Default repository is fail-closed [UnconfiguredModuleProfileRepository].
class ModuleProfileViewModel extends ChangeNotifier {
  ModuleProfileViewModel({
    required this.config,
    ModuleProfileRepository? repository,
    IProfilePhotoPickerService? photoPickerService,
    IProfilePhotoProcessorService? photoProcessorService,
    this.isSocialAuthorizedByServer = true,
    String? accountId,
    ProfileSetupAccess? access,
    SessionController? sessionController,
  })  : _repository = repository ?? const UnconfiguredModuleProfileRepository(),
        _photoPickerService =
            photoPickerService ?? ProfilePhotoPickerServiceImpl(),
        _photoProcessorService =
            photoProcessorService ?? ProfilePhotoProcessorServiceImpl(),
        _accountId = accountId ?? access?.accountId,
        _access = access,
        _session = sessionController {
    _unregisterSessionClearer = _session?.registerPrivateStateClearer(() {
      _access = null;
      resetDraft();
    });
  }

  final ProfileCreationConfig config;
  final ModuleProfileRepository _repository;
  final IProfilePhotoPickerService _photoPickerService;
  final IProfilePhotoProcessorService _photoProcessorService;
  final bool isSocialAuthorizedByServer;

  String _displayName = '';
  String _aboutMe = '';
  String _location = '';
  bool _isLocationCleared = false;
  String? _accountId;
  ProfileSetupAccess? _access;
  final SessionController? _session;
  VoidCallback? _unregisterSessionClearer;
  String? _profilePhotoPath;
  ProcessedPhoto? _profilePhoto;
  List<String> _additionalPhotoPaths = [];
  final Map<String, ProcessedPhoto> _additionalPhotos = {};
  bool _isFaceVerified = false;

  bool _isLoading = false;
  bool _isPhotoLoading = false;
  String? _displayNameError;
  String? _aboutMeError;
  String? _photoError;
  String? _generalError;
  int _operationGeneration = 0;
  int _nameCheckGeneration = 0;
  int _submissionGeneration = 0;
  bool _disposed = false;
  bool _isNavigating = false;
  bool _hasNavigated = false;
  bool get hasNavigated => _hasNavigated;
  bool _isLocationLoading = false;
  bool _locationServiceUnavailable = false;
  List<String> _locationOptions = [];
  int _locationGeneration = 0;

  bool get isLocationLoading => _isLocationLoading;
  bool get locationServiceUnavailable => _locationServiceUnavailable;
  List<String> get locationOptions => List.unmodifiable(_locationOptions);

  Future<void> loadLocations() async {
    if (_disposed || _isLocationLoading) return;
    final generation = ++_locationGeneration;
    _isLocationLoading = true;
    _locationServiceUnavailable = false;
    notifyListeners();
    try {
      final repository = _repository;
      if (repository is! ProfileLocationCatalogRepository) {
        throw StateError('Location catalog is unconfigured.');
      }
      final options = await (repository as ProfileLocationCatalogRepository)
          .loadProfileLocations();
      if (_disposed || generation != _locationGeneration) return;
      if (options.any((item) => item.trim().isEmpty) ||
          options.toSet().length != options.length) {
        throw StateError('Invalid catalog.');
      }
      _locationOptions = List.unmodifiable(options);
    } catch (_) {
      if (!_disposed && generation == _locationGeneration) {
        _locationOptions = [];
        _locationServiceUnavailable = true;
      }
    } finally {
      if (!_disposed && generation == _locationGeneration) {
        _isLocationLoading = false;
        notifyListeners();
      }
    }
  }

  Timer? _debounceTimer;

  DisplayNameAvailabilityState _availabilityState =
      DisplayNameAvailabilityState.none;
  ProfileSubmissionResult? _lastSubmissionResult;

  // Getters
  String get displayName => _displayName;
  String get aboutMe => _aboutMe;
  String get location => _location;
  bool get isLocationCleared => _isLocationCleared;
  String? get accountId => _accountId;
  String? get profilePhotoPath => _profilePhotoPath;
  ProcessedPhoto? get profilePhoto => _profilePhoto;
  List<String> get additionalPhotoPaths =>
      List.unmodifiable(_additionalPhotoPaths);
  bool get canAddMoreAdditionalPhotos =>
      _additionalPhotoPaths.length < config.maxAdditionalPhotos;
  bool get isFaceVerified => _isFaceVerified;
  bool get isLoading => _isLoading;
  bool get isPhotoLoading => _isPhotoLoading;

  String? get displayNameError => _displayNameError;
  String? get aboutMeError => _aboutMeError;
  String? get photoError => _photoError;
  String? get generalError => _generalError;
  String? get errorMessage => _generalError ?? _displayNameError ?? _photoError;
  DisplayNameAvailabilityState get availabilityState => _availabilityState;
  ProfileSubmissionResult? get lastSubmissionResult => _lastSubmissionResult;

  int get aboutMeCharCount => _aboutMe.characters.length;

  /// Validates a display name candidate string.
  ///
  /// Returns `null` if valid, or an error string if invalid.
  String? validateDisplayName(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'Display name is required.';
    }
    final trimmed = name.trim();
    if (trimmed.characters.length < 3) {
      return 'Display name must be at least 3 characters.';
    }
    if (trimmed.characters.length > 30) {
      return 'Display name cannot exceed 30 characters.';
    }
    if (trimmed.runes.any(
        (r) => (r >= 0 && r <= 31) || (r >= 127 && r <= 159) || r == 0x200B)) {
      return 'Display name contains invalid characters.';
    }
    return null;
  }

  /// Validates an About Me candidate string.
  ///
  /// Returns `null` if valid, or an error string if exceeding character limits.
  String? validateAboutMe(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (value.characters.length > config.aboutMeMaxLength) {
      return 'About Me cannot exceed ${config.aboutMeMaxLength} characters.';
    }
    if (value.length > 100) {
      return 'This text exceeds the service limit of 100 UTF-16 units. Please shorten it.';
    }
    return null;
  }

  /// Alias for setting the main profile photo.
  Future<void> setMainPhoto(String path) => setProfilePhoto(path);

  void setAccess(ProfileSetupAccess? access) {
    if (_disposed) return;
    _access = access;
    _accountId = access?.accountId;
    reset();
  }

  /// Binds the current draft to an authenticated account identity.
  void setAccountId(String? id) {
    if (_disposed || id == _accountId) return;
    _access = null;
    resetDraft(newAccountId: id);
  }

  bool get hasValidProcessedMainPhoto {
    final photo = _profilePhoto;
    return photo != null &&
        photo.path == _profilePhotoPath &&
        photo.isSquare &&
        photo.width == photo.height &&
        photo.width > 0 &&
        photo.width <= 1024 &&
        photo.byteSize > 0 &&
        photo.isWithinSizeLimit &&
        photo.mimeType == 'image/jpeg' &&
        File(photo.path).existsSync();
  }

  /// Whether all current inputs pass client-side validation rules.
  bool get isFormValid {
    if (validateDisplayName(_displayName) != null ||
        validateAboutMe(_aboutMe) != null) {
      return false;
    }
    if (_availabilityState != DisplayNameAvailabilityState.available) {
      return false;
    }
    if (config.isProfilePhotoRequired &&
        (_profilePhotoPath == null || _profilePhotoPath!.trim().isEmpty)) {
      return false;
    }
    if (config.requiresSocialEligibility && !isSocialAuthorizedByServer) {
      return false;
    }
    return true;
  }

  /// Builds a [ModuleProfileDraft] snapshot of the current form state.
  ModuleProfileDraft toDraft() {
    return ModuleProfileDraft(
      moduleId: config.moduleId,
      displayName: _displayName.trim(),
      aboutMe: _aboutMe.trim().isEmpty ? '' : _aboutMe,
      location: _location,
      isLocationCleared: _isLocationCleared,
      profilePhotoPath: _profilePhotoPath,
      additionalPhotoPaths: List.unmodifiable(_additionalPhotoPaths),
      isFaceVerified: _isFaceVerified,
      accountId: _accountId,
    );
  }

  /// Updates the display name, runs local validation and initiates debounced availability check.
  void setDisplayName(String value, {bool debounce = true}) {
    if (_disposed || _isLoading || _isNavigating) return;
    ++_nameCheckGeneration;
    _lastSubmissionResult = null;
    _hasNavigated = false;
    _displayName = value;
    final trimmed = value.trim();

    if (trimmed.isEmpty) {
      _displayNameError = null;
      _availabilityState = DisplayNameAvailabilityState.none;
      _debounceTimer?.cancel();
      notifyListeners();
      return;
    }

    if (trimmed.characters.length < 3) {
      _displayNameError = 'Display name must be at least 3 characters.';
      _availabilityState = DisplayNameAvailabilityState.invalid;
      _debounceTimer?.cancel();
      notifyListeners();
      return;
    }

    if (trimmed.characters.length > 30) {
      _displayNameError = 'Display name cannot exceed 30 characters.';
      _availabilityState = DisplayNameAvailabilityState.invalid;
      _debounceTimer?.cancel();
      notifyListeners();
      return;
    }

    // Reject ASCII and Unicode control characters
    if (trimmed.runes.any(
        (r) => (r >= 0 && r <= 31) || (r >= 127 && r <= 159) || r == 0x200B)) {
      _displayNameError = 'Display name contains invalid characters.';
      _availabilityState = DisplayNameAvailabilityState.invalid;
      _debounceTimer?.cancel();
      notifyListeners();
      return;
    }

    _displayNameError = null;
    _availabilityState = DisplayNameAvailabilityState.checking;
    notifyListeners();

    _debounceTimer?.cancel();
    if (debounce) {
      _debounceTimer = Timer(const Duration(milliseconds: 300), () {
        checkDisplayNameAvailability();
      });
    } else {
      checkDisplayNameAvailability();
    }
  }

  /// Checks the availability of the current display name against the repository.
  Future<void> checkDisplayNameAvailability({String? directName}) async {
    final name = (directName ?? _displayName).trim();
    if (_disposed ||
        validateDisplayName(name) != null ||
        name != _displayName.trim()) {
      return;
    }

    _debounceTimer?.cancel();
    _availabilityState = DisplayNameAvailabilityState.checking;
    notifyListeners();
    final int currentGen = ++_nameCheckGeneration;
    final account = _accountId;

    try {
      final isAvailable = await _repository.checkDisplayNameAvailability(
        config.moduleId,
        name,
      );

      // Stale response protection
      if (_disposed ||
          currentGen != _nameCheckGeneration ||
          account != _accountId ||
          name != _displayName.trim()) return;

      if (isAvailable) {
        _availabilityState = DisplayNameAvailabilityState.available;
        _displayNameError = null;
      } else {
        _availabilityState = DisplayNameAvailabilityState.unavailable;
        _displayNameError = 'Display name is already taken in this module.';
      }
      notifyListeners();
    } catch (_) {
      if (_disposed ||
          currentGen != _nameCheckGeneration ||
          account != _accountId ||
          name != _displayName.trim()) return;
      _availabilityState = DisplayNameAvailabilityState.serviceUnavailable;
      notifyListeners();
    }
  }

  /// Updates the About Me text, respecting the 100-character UI constraint.
  void setAboutMe(String value) {
    if (_disposed || _isLoading || _isNavigating) return;
    _lastSubmissionResult = null;
    _aboutMe = value;
    _aboutMeError = validateAboutMe(value);
    notifyListeners();
  }

  /// Sets the selected location.
  void setLocation(String value) {
    if (_disposed || _isLoading || _isNavigating) return;
    _lastSubmissionResult = null;
    _location = value;
    _isLocationCleared = false;
    notifyListeners();
  }

  /// Clears the selected location.
  void clearLocation() {
    if (_disposed || _isLoading || _isNavigating) return;
    _lastSubmissionResult = null;
    _location = '';
    _isLocationCleared = true;
    notifyListeners();
  }

  /// Directly sets the primary profile photo path (used in tests or manual overrides).
  Future<void> setProfilePhoto(String path) async {
    if (_disposed || _isLoading || _isNavigating) return;
    ++_operationGeneration;
    _profilePhoto = null;
    _lastSubmissionResult = null;
    _profilePhotoPath = path;
    _photoError = null;
    notifyListeners();
  }

  /// Picks and processes the main profile photo with square crop.
  ///
  /// Preserves previous valid photo if picking, cropping, or processing fails or cancels.
  Future<void> pickProfilePhoto({
    BuildContext? context,
    PhotoSource? source,
    String? directPath,
    Rect? directCropRect,
  }) async {
    if (_disposed || _isLoading || _isPhotoLoading) return;
    final int currentGen = ++_operationGeneration;

    PhotoSource? chosenSource = source;
    if (chosenSource == null && directPath == null) {
      if (context == null) return;
      chosenSource = await PhotoSourceBottomSheet.show(context);
      if (chosenSource == null) return; // User cancelled source selection
    }

    _isPhotoLoading = true;
    _photoError = null;
    notifyListeners();

    try {
      final String? rawPath =
          directPath ?? await _photoPickerService.pickPhoto(chosenSource!);

      if (rawPath == null) {
        // User cancelled picker
        if (!_disposed && currentGen == _operationGeneration) {
          _isPhotoLoading = false;
          notifyListeners();
        }
        return;
      }

      // 1. Source image technical validation (magic bytes, dimensions)
      final validation =
          await _photoProcessorService.validateSourceImage(rawPath);
      if (!validation.isSuccess) {
        if (!_disposed && currentGen == _operationGeneration) {
          _photoError = validation.message;
          _isPhotoLoading = false;
          notifyListeners();
        }
        return;
      }

      // 2. Interactive Square Cropping (1:1 aspect ratio)
      Rect? cropRect = directCropRect;
      if (cropRect == null && context != null && context.mounted) {
        cropRect = await PhotoCropScreen.start(context, File(rawPath));
        if (cropRect == null) {
          // User cancelled crop -> preserve previous valid photo
          if (!_disposed && currentGen == _operationGeneration) {
            _isPhotoLoading = false;
            notifyListeners();
          }
          return;
        }
      }

      // 3. Process & sanitize (bake orientation, square crop, resize max 1024, strip EXIF/GPS, compress)
      final processed = await _photoProcessorService.processMainPhoto(
        sourcePath: rawPath,
        cropRect: cropRect,
      );

      if (_disposed || currentGen != _operationGeneration) {
        // Discard stale result
        await _photoProcessorService.cleanupTemporaryPhoto(processed.path);
        return;
      }

      // Clean up previous application-owned temp photo if replacing
      if (_profilePhotoPath != null) {
        await _photoProcessorService.cleanupTemporaryPhoto(_profilePhotoPath!);
      }

      if (_disposed || currentGen != _operationGeneration) {
        await _photoProcessorService.cleanupTemporaryPhoto(processed.path);
        return;
      }
      _lastSubmissionResult = null;
      _profilePhoto = processed;
      _profilePhotoPath = processed.path;
      _photoError = null;
      _isPhotoLoading = false;
      notifyListeners();
    } catch (e) {
      if (!_disposed && currentGen == _operationGeneration) {
        _photoError = e.toString().replaceFirst('Exception: ', '');
        _isPhotoLoading = false;
        notifyListeners();
      }
    }
  }

  /// Removes the primary profile photo.
  void removeProfilePhoto() {
    if (_disposed || _isLoading || _isNavigating) return;
    ++_operationGeneration;
    _isPhotoLoading = false;
    _lastSubmissionResult = null;
    if (_profilePhotoPath != null) {
      _photoProcessorService.cleanupTemporaryPhoto(_profilePhotoPath!);
    }
    _profilePhotoPath = null;
    _profilePhoto = null;
    _isFaceVerified = false;
    if (config.isProfilePhotoRequired) {
      _photoError = 'Profile photo is required for Social.';
    } else {
      _photoError = null;
    }
    notifyListeners();
  }

  /// Picks and processes an additional slot photo, preserving original visual aspect ratio.
  Future<void> pickAdditionalPhoto({
    required int slotIndex,
    BuildContext? context,
    PhotoSource? source,
    String? directPath,
  }) async {
    if (_disposed || _isLoading || _isPhotoLoading) return;
    if (slotIndex < 0 || slotIndex >= config.maxAdditionalPhotos) return;
    if (_additionalPhotoPaths.length >= config.maxAdditionalPhotos &&
        slotIndex >= _additionalPhotoPaths.length) {
      return; // 4th photo cannot be added
    }

    final int currentGen = ++_operationGeneration;

    PhotoSource? chosenSource = source;
    if (chosenSource == null && directPath == null) {
      if (context == null) return;
      chosenSource = await PhotoSourceBottomSheet.show(context);
      if (chosenSource == null) return;
    }

    _isPhotoLoading = true;
    _photoError = null;
    notifyListeners();

    try {
      final String? rawPath =
          directPath ?? await _photoPickerService.pickPhoto(chosenSource!);

      if (rawPath == null) {
        if (!_disposed && currentGen == _operationGeneration) {
          _isPhotoLoading = false;
          notifyListeners();
        }
        return;
      }

      // 1. Source image technical validation
      final validation =
          await _photoProcessorService.validateSourceImage(rawPath);
      if (!validation.isSuccess) {
        if (!_disposed && currentGen == _operationGeneration) {
          _photoError = validation.message;
          _isPhotoLoading = false;
          notifyListeners();
        }
        return;
      }

      // 2. Process additional photo (preserves aspect ratio, resizes max 1024, strips EXIF/GPS, compresses)
      final processed = await _photoProcessorService.processAdditionalPhoto(
        sourcePath: rawPath,
      );

      if (_disposed || currentGen != _operationGeneration) {
        await _photoProcessorService.cleanupTemporaryPhoto(processed.path);
        return;
      }

      _lastSubmissionResult = null;
      _additionalPhotos[processed.path] = processed;
      // 3. Update slot atomically
      if (slotIndex < _additionalPhotoPaths.length) {
        // Replace existing slot
        final oldPath = _additionalPhotoPaths[slotIndex];
        await _photoProcessorService.cleanupTemporaryPhoto(oldPath);
        if (_disposed || currentGen != _operationGeneration) {
          await _photoProcessorService.cleanupTemporaryPhoto(processed.path);
          return;
        }
        final updated = List<String>.from(_additionalPhotoPaths);
        updated[slotIndex] = processed.path;
        _additionalPhotoPaths = updated;
      } else {
        // Add new slot
        _additionalPhotoPaths = [..._additionalPhotoPaths, processed.path];
      }

      _photoError = null;
      _isPhotoLoading = false;
      notifyListeners();
    } catch (e) {
      if (!_disposed && currentGen == _operationGeneration) {
        _photoError = e.toString().replaceFirst('Exception: ', '');
        _isPhotoLoading = false;
        notifyListeners();
      }
    }
  }

  /// Adds a photo to the gallery directly up to [config.maxAdditionalPhotos] (3).
  bool addAdditionalPhoto(String path) {
    if (_disposed ||
        _isLoading ||
        _additionalPhotoPaths.length >= config.maxAdditionalPhotos) {
      return false;
    }
    _additionalPhotoPaths = [..._additionalPhotoPaths, path];
    notifyListeners();
    return true;
  }

  /// Removes a gallery photo at the specified index.
  void removeAdditionalPhoto(int index) {
    if (_disposed || _isLoading || _isNavigating) return;
    ++_operationGeneration;
    _lastSubmissionResult = null;
    if (index >= 0 && index < _additionalPhotoPaths.length) {
      final oldPath = _additionalPhotoPaths[index];
      _additionalPhotos.remove(oldPath);
      _photoProcessorService.cleanupTemporaryPhoto(oldPath);
      final updated = List<String>.from(_additionalPhotoPaths);
      updated.removeAt(index);
      _additionalPhotoPaths = updated;
      notifyListeners();
    }
  }

  /// Replaces a gallery photo at the specified index.
  void replaceAdditionalPhoto(int index, String newPath) {
    if (_disposed || _isLoading || _isNavigating) return;
    ++_operationGeneration;
    _lastSubmissionResult = null;
    if (index >= 0 && index < _additionalPhotoPaths.length) {
      final oldPath = _additionalPhotoPaths[index];
      _additionalPhotos.remove(oldPath);
      _photoProcessorService.cleanupTemporaryPhoto(oldPath);
      final updated = List<String>.from(_additionalPhotoPaths);
      updated[index] = newPath;
      _additionalPhotoPaths = updated;
      notifyListeners();
    }
  }

  /// Clears in-memory photograph state and releases application-owned temp files.
  void clearPhotos() {
    ++_operationGeneration;
    _isPhotoLoading = false;
    _lastSubmissionResult = null;
    if (_profilePhotoPath != null) {
      _photoProcessorService.cleanupTemporaryPhoto(_profilePhotoPath!);
      _profilePhotoPath = null;
      _profilePhoto = null;
    }
    for (final p in _additionalPhotoPaths) {
      _photoProcessorService.cleanupTemporaryPhoto(p);
    }
    _additionalPhotoPaths = [];
    _additionalPhotos.clear();
    _photoError = null;
    notifyListeners();
  }

  /// In-memory draft representation of the current form state.
  ModuleProfileDraft get draft => toDraft();

  /// Resets all form fields and photograph state to empty.
  Future<void> reset() async {
    if (_disposed) return;
    ++_nameCheckGeneration;
    ++_operationGeneration;
    ++_submissionGeneration;
    ++_locationGeneration;
    _locationOptions = [];
    _isLocationLoading = false;
    _locationServiceUnavailable = false;
    _isLoading = false;
    _isPhotoLoading = false;
    _debounceTimer?.cancel();
    _displayName = '';
    _aboutMe = '';
    _location = '';
    _isLocationCleared = false;
    _availabilityState = DisplayNameAvailabilityState.none;
    _displayNameError = null;
    _aboutMeError = null;
    _photoError = null;
    _generalError = null;
    _lastSubmissionResult = null;
    _isNavigating = false;
    _hasNavigated = false;
    clearPhotos();
    notifyListeners();
  }

  /// Resets the draft and optionally assigns a new authenticated account ID.
  Future<void> resetDraft({String? newAccountId}) async {
    _accountId = newAccountId;
    if (_access?.accountId != newAccountId) _access = null;
    await reset();
    notifyListeners();
  }

  /// Validates and submits the profile draft.
  Future<bool> saveProfile() async {
    if (_disposed || _isLoading || _isPhotoLoading) return false;
    if (_lastSubmissionResult?.isSuccess == true) return true;
    _generalError = null;
    _displayNameError = validateDisplayName(_displayName);
    _aboutMeError = validateAboutMe(_aboutMe);
    if (_displayNameError != null || _aboutMeError != null) {
      _lastSubmissionResult = ProfileSubmissionResult.failure(
        moduleId: config.moduleId,
        errorMessage: _displayNameError ?? _aboutMeError!,
      );
      notifyListeners();
      return false;
    }
    if (config.requiresSocialEligibility && !isSocialAuthorizedByServer) {
      _generalError =
          'Social is restricted to members aged 18 and older. Module eligibility required.';
      notifyListeners();
      return false;
    }
    if (config.isProfilePhotoRequired &&
        (_profilePhotoPath == null || _profilePhotoPath!.trim().isEmpty)) {
      _photoError = 'Profile photo is required for Social.';
      _generalError = 'Main profile photo is required for Social.';
      notifyListeners();
      return false;
    }

    if (config.isProfilePhotoRequired && !hasValidProcessedMainPhoto) {
      _photoError = 'Select and process a valid main profile photo for Social.';
      notifyListeners();
      return false;
    }
    if ((_profilePhotoPath != null && !hasValidProcessedMainPhoto) ||
        _additionalPhotoPaths.any((path) {
          final photo = _additionalPhotos[path];
          return photo == null ||
              photo.byteSize <= 0 ||
              !photo.isWithinSizeLimit ||
              photo.width <= 0 ||
              photo.height <= 0 ||
              photo.width > 1024 ||
              photo.height > 1024 ||
              photo.mimeType != 'image/jpeg' ||
              !File(path).existsSync();
        })) {
      _photoError = 'Selected photos must be processed before submission.';
      notifyListeners();
      return false;
    }
    final access = _access;
    final session = _session?.backendSession;
    if (access == null ||
        access.accountId != _accountId ||
        !access.permits(config.moduleId) ||
        (_session != null &&
            (session == null || session.subject != access.sessionSubject))) {
      _generalError =
          'Profile setup authorization is unavailable. Please sign in and review eligibility and policies.';
      notifyListeners();
      return false;
    }

    // Lock the candidate before awaiting availability or persistence.
    final generation = ++_submissionGeneration;
    _isLoading = true;
    notifyListeners();
    try {
      await checkDisplayNameAvailability();
      if (_disposed ||
          generation != _submissionGeneration ||
          (_session != null && _session.backendSession != session))
        return false;
      if (_availabilityState != DisplayNameAvailabilityState.available) {
        _generalError = _availabilityState ==
                DisplayNameAvailabilityState.unavailable
            ? null
            : 'Unable to save profile. Availability service temporarily unavailable.';
        _lastSubmissionResult = ProfileSubmissionResult.failure(
          moduleId: config.moduleId,
          errorMessage: _displayNameError ?? _generalError!,
          isNameConflict:
              _availabilityState == DisplayNameAvailabilityState.unavailable,
        );
        return false;
      }
      final accepted = _lastSubmissionResult;
      if (accepted?.isSuccess == true) return true;
      final candidate = toDraft();
      final result = await _repository.submitProfile(candidate);
      if (_disposed ||
          generation != _submissionGeneration ||
          (_session != null && _session.backendSession != session))
        return false;
      if (result.moduleId != config.moduleId ||
          (result.isSuccess && result.nextRoute != config.preferencesRoute)) {
        throw StateError('Invalid submission handoff.');
      }
      _lastSubmissionResult = result;
      if (!result.isSuccess) {
        if (result.isNameConflict) {
          _availabilityState = DisplayNameAvailabilityState.unavailable;
          _displayNameError = 'Display name is already taken in this module.';
        } else {
          _generalError = result.errorMessage;
        }
      }
      return result.isSuccess;
    } catch (_) {
      if (_disposed ||
          generation != _submissionGeneration ||
          (_session != null && _session.backendSession != session))
        return false;
      _generalError =
          'Unable to save profile. Service temporarily unavailable.';
      _lastSubmissionResult = ProfileSubmissionResult.failure(
        moduleId: config.moduleId,
        errorMessage: _generalError!,
      );
      return false;
    } finally {
      if (!_disposed && generation == _submissionGeneration) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> openPreferences(
    FutureOr<bool> Function(ProfileSubmissionResult result) navigate,
  ) async {
    final result = _lastSubmissionResult;
    if (_disposed ||
        _isNavigating ||
        _hasNavigated ||
        result == null ||
        !result.isSuccess ||
        result.moduleId != config.moduleId ||
        result.nextRoute != config.preferencesRoute) {
      return false;
    }
    final generation = _submissionGeneration;
    _isNavigating = true;
    try {
      final opened = await navigate(result);
      if (_disposed || generation != _submissionGeneration) return false;
      _hasNavigated = opened;
      _generalError = opened
          ? null
          : 'Preferences flow is currently unavailable. Please check back later.';
      return opened;
    } catch (_) {
      if (!_disposed && generation == _submissionGeneration) {
        _generalError =
            'Preferences flow is currently unavailable. Please check back later.';
      }
      return false;
    } finally {
      if (!_disposed && generation == _submissionGeneration) {
        _isNavigating = false;
        notifyListeners();
      }
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    clearPhotos();
    _unregisterSessionClearer?.call();
    _disposed = true;
    ++_nameCheckGeneration;
    ++_operationGeneration;
    ++_submissionGeneration;
    _debounceTimer?.cancel();
    super.dispose();
  }
}
