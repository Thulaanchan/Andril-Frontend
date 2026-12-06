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
  });

  final HttpHobbiesCommunityRepository Function()? repositoryBuilder;
  final VoidCallback onBack;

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
    if (builder == null) return;
    final requestId = ++_activeRequestId;
    try {
      final activityStyle = next.activityPreferences.isEmpty
          ? null
          : next.activityPreferences.first.wireName;
      final saved = await builder().savePreferences(
        interests: next.selectedInterestIds,
        activityStyle: activityStyle,
        isDiscoverableForConnections: true,
        expectedRevision: _preferences.revision > 0 ? _preferences.revision : null,
      );
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _preferences = _mapSnapshot(saved);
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
      onSavePreferences: widget.repositoryBuilder == null ? null : _save,
      onRetry: _load,
      onBack: widget.onBack,
    );
  }
}
