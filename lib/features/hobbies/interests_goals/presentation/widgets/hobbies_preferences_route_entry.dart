import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

import '../../../connections/data/repositories/http_hobbies_community_repository.dart';
import '../../domain/entities/hobbies_preferences.dart';
import '../screens/hobbies_preferences_screen.dart';

/// Route-owned wrapper connecting [HobbiesPreferencesScreen] to
/// [HttpHobbiesCommunityRepository] (`/api/v1/hobbies/preferences`).
class HobbiesPreferencesRouteEntry extends StatefulWidget {
  const HobbiesPreferencesRouteEntry({
    super.key,
    required this.repositoryBuilder,
    required this.onBack,
    this.catalogue = HobbiesPreferencesPolicy.provisionalSeedCatalogue,
  });

  final HttpHobbiesCommunityRepository Function()? repositoryBuilder;
  final VoidCallback onBack;
  final HobbiesPreferencesCatalogue catalogue;

  @override
  State<HobbiesPreferencesRouteEntry> createState() =>
      _HobbiesPreferencesRouteEntryState();
}

class _HobbiesPreferencesRouteEntryState
    extends State<HobbiesPreferencesRouteEntry> {
  HobbiesPreferencesScreenState _screenState =
      HobbiesPreferencesScreenState.unavailable;
  HobbiesPreferences _preferences = const HobbiesPreferences();
  int _activeRequestId = 0;
  bool _saving = false;
  bool _conflict = false;
  String? _saveMessage;
  String? _unmappedActivityStyle;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final builder = widget.repositoryBuilder;
    if (builder == null) {
      setState(() {
        _screenState = HobbiesPreferencesScreenState.unavailable;
      });
      return;
    }

    final requestId = ++_activeRequestId;
    setState(() {
      _screenState = HobbiesPreferencesScreenState.loading;
    });

    try {
      final snapshot = await builder().getPreferences();
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _preferences = _mapSnapshot(snapshot);
        _unmappedActivityStyle = _preferences.activityPreferences.isEmpty
            ? snapshot.activityStyle
            : null;
        _conflict = false;
        _saveMessage = null;
        _screenState = HobbiesPreferencesScreenState.ready;
      });
    } on HandoffFailure catch (e) {
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _screenState = _isDenied(e.issue)
            ? HobbiesPreferencesScreenState.accessDenied
            : HobbiesPreferencesScreenState.error;
      });
    } catch (_) {
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _screenState = HobbiesPreferencesScreenState.error;
      });
    }
  }

  Future<void> _save(HobbiesPreferences next) async {
    final builder = widget.repositoryBuilder;
    if (builder == null ||
        _saving ||
        _conflict ||
        !widget.catalogue.isAcceptedForProduction)
      return;
    if (next.activityPreferences.length > 1 ||
        next.selectedGoalIds.isNotEmpty ||
        next.experienceLevelsByInterest.isNotEmpty ||
        next.availabilityPreferences.isNotEmpty) {
      setState(
        () => _saveMessage =
            'These additional choices cannot be saved here yet. Your saved preferences have not changed.',
      );
      return;
    }
    final requestId = ++_activeRequestId;
    setState(() {
      _saving = true;
      _saveMessage = null;
    });
    try {
      final activityStyle = next.activityPreferences.isEmpty
          ? _unmappedActivityStyle
          : next.activityPreferences.single.wireName;
      final saved = await builder().savePreferences(
        interests: next.selectedInterestIds,
        activityStyle: activityStyle,
        // Editing interests is not a privacy opt-in.
        isDiscoverableForConnections: _preferences.isDiscoverableForConnections,
        expectedRevision: _preferences.revision > 0
            ? _preferences.revision
            : null,
      );
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _preferences = _mapSnapshot(saved);
        _unmappedActivityStyle = _preferences.activityPreferences.isEmpty
            ? saved.activityStyle
            : null;
        _screenState = HobbiesPreferencesScreenState.ready;
        _saveMessage = 'Preferences saved.';
      });
    } on HandoffFailure catch (failure) {
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        if (_isDenied(failure.issue) ||
            failure.issue == HandoffIssue.sessionChanged) {
          _preferences = const HobbiesPreferences();
          _screenState = HobbiesPreferencesScreenState.accessDenied;
        } else {
          _conflict = failure.issue == HandoffIssue.conflict;
          _saveMessage = _conflict
              ? 'Your saved preferences changed. Reload them before saving again.'
              : 'Saving could not be confirmed. Your choices are still here; you can retry.';
        }
      });
    } catch (_) {
      if (mounted && requestId == _activeRequestId)
        setState(
          () => _saveMessage =
              'Saving could not be confirmed. Your choices are still here; you can retry.',
        );
    } finally {
      if (mounted && requestId == _activeRequestId)
        setState(() => _saving = false);
    }
  }

  Future<void> _reloadSaved() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reload saved preferences?'),
        content: const Text(
          'This discards your unsaved choices and loads the current saved preferences.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reload'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) await _load();
  }

  static bool _isDenied(HandoffIssue issue) =>
      issue == HandoffIssue.forbidden ||
      issue == HandoffIssue.reauthenticationRequired ||
      issue == HandoffIssue.verificationRequired;

  static HobbiesPreferences _mapSnapshot(HobbiesPreferencesSnapshot snapshot) {
    final activities = <HobbiesActivityPreference>{};
    if (snapshot.activityStyle != null) {
      for (final value in HobbiesActivityPreference.values) {
        if (value.wireName == snapshot.activityStyle) {
          activities.add(value);
        }
      }
    }
    return HobbiesPreferences(
      revision: snapshot.revision,
      isDiscoverableForConnections: snapshot.isDiscoverableForConnections,
      hasCompletedSetup: snapshot.revision > 0,
      selectedInterestIds: snapshot.interests,
      activityPreferences: activities,
    );
  }

  @override
  Widget build(BuildContext context) {
    return HobbiesPreferencesScreen(
      screenState: _screenState,
      initialPreferences: _preferences,
      catalogue: widget.catalogue,
      contractFieldsOnly: true,
      isSaving: _saving,
      saveMessage: _saveMessage,
      saveBlocked: _conflict,
      onReloadSaved: _conflict ? _reloadSaved : null,
      onSavePreferences: widget.repositoryBuilder == null ? null : _save,
      onRetry: _load,
      onBack: widget.onBack,
    );
  }
}
