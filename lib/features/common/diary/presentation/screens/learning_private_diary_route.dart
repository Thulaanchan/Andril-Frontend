import 'package:flutter/material.dart';
import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../../../learning/profile/domain/entities/learning_profile.dart';
import '../../../../learning/profile/domain/repositories/profile_repository.dart';
import '../../data/learning_diary_repository.dart';
import 'private_diary_screen.dart';

/// Resolves the backend-issued Learning owner before mounting private content.
class LearningPrivateDiaryRoute extends StatefulWidget {
  const LearningPrivateDiaryRoute(
      {super.key,
      required this.api,
      required this.session,
      required this.profiles});
  final AndrilApiClient? api;
  final SessionController? session;
  final ProfileRepository? profiles;
  @override
  State<LearningPrivateDiaryRoute> createState() => _State();
}

class _State extends State<LearningPrivateDiaryRoute> {
  LearningDiaryRepository? _repository;
  String? _profile;
  bool _loading = true;
  bool _disposed = false;
  VoidCallback? _unregister;
  @override
  void initState() {
    super.initState();
    _unregister = widget.session?.registerPrivateStateClearer(_clear);
    _resolve();
  }

  void _clear() {
    _repository?.dispose();
    _repository = null;
    _profile = null;
    if (mounted && !_disposed) setState(() => _loading = false);
  }

  Future<void> _resolve() async {
    final session = widget.session;
    final actor = session?.backendSession;
    final profiles = widget.profiles;
    final api = widget.api;
    if (actor != null && session != null && profiles != null && api != null) {
      try {
        final result = await profiles.getProfile();
        if (_disposed || !mounted || session.backendSession != actor) return;
        if (result is ProfileSuccess<LearningProfile> &&
            result.data.isActivated) {
          _profile = result.data.profileId;
          _repository = LearningDiaryRepository(api, session, _profile!);
        }
      } catch (_) {/* Withhold private content on unavailable identity. */}
    }
    if (mounted && !_disposed) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _disposed = true;
    _unregister?.call();
    _repository?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final repo = _repository;
    final profile = _profile;
    if (repo == null || profile == null)
      return const Scaffold(
          body: Center(
              child: Text(
                  'Private Learning Diary is unavailable or access is denied.')));
    return PrivateDiaryScreen(
        key: ValueKey(profile),
        currentUserId: profile,
        ownerModuleProfileId: profile,
        repository: repo);
  }
}
