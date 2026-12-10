import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';

import '../../domain/entities/hobbies_preferences.dart';

enum HobbiesPreferencesScreenState {
  unavailable,
  loading,
  ready,
  error,
  accessDenied,
}

/// Hobbies-only Interests, Goals & Preferences screen (CF-02 / H02 / Task 02).
///
/// Enforces zero minimum selections, no automatic selection, `T2-B05 Option A`
/// Skip-preservation vs separate explicit Clear, retired-item preservation, and
/// fail-closed unavailability until the exact backend catalogue is accepted.
class HobbiesPreferencesScreen extends StatefulWidget {
  const HobbiesPreferencesScreen({
    super.key,
    this.screenState = HobbiesPreferencesScreenState.unavailable,
    this.initialPreferences = const HobbiesPreferences(),
    this.catalogue = HobbiesPreferencesPolicy.provisionalSeedCatalogue,
    this.onSavePreferences,
    this.onSkipPreferences,
    this.onClearPreferences,
    this.onRetry,
    this.onBack,
    this.errorMessage,
    this.contractFieldsOnly = false,
    this.isSaving = false,
    this.saveBlocked = false,
    this.saveMessage,
    this.onReloadSaved,
  });

  final HobbiesPreferencesScreenState screenState;
  final HobbiesPreferences initialPreferences;
  final HobbiesPreferencesCatalogue catalogue;
  final ValueChanged<HobbiesPreferences>? onSavePreferences;
  final ValueChanged<HobbiesPreferences>? onSkipPreferences;
  final ValueChanged<HobbiesPreferences>? onClearPreferences;
  final VoidCallback? onRetry;
  final VoidCallback? onBack;
  final String? errorMessage;
  final bool contractFieldsOnly;
  final bool isSaving;
  final bool saveBlocked;
  final String? saveMessage;
  final VoidCallback? onReloadSaved;

  @override
  State<HobbiesPreferencesScreen> createState() =>
      _HobbiesPreferencesScreenState();
}

class _HobbiesPreferencesScreenState extends State<HobbiesPreferencesScreen> {
  late Set<String> _selectedInterestIds;
  late Map<String, HobbiesInterestExperienceLevel> _experienceLevels;
  late Set<String> _selectedGoalIds;
  late Set<HobbiesActivityPreference> _activityPreferences;
  late Set<HobbiesAvailabilityPreference> _availabilityPreferences;
  String? _bannerNotice;

  @override
  void initState() {
    super.initState();
    _syncFromInitial(widget.initialPreferences);
  }

  @override
  void didUpdateWidget(covariant HobbiesPreferencesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPreferences != widget.initialPreferences) {
      _syncFromInitial(widget.initialPreferences);
    }
  }

  void _syncFromInitial(HobbiesPreferences prefs) {
    _selectedInterestIds = Set<String>.from(prefs.selectedInterestIds);
    _experienceLevels = Map<String, HobbiesInterestExperienceLevel>.from(
      prefs.experienceLevelsByInterest,
    );
    _selectedGoalIds = Set<String>.from(prefs.selectedGoalIds);
    _activityPreferences = Set<HobbiesActivityPreference>.from(
      prefs.activityPreferences,
    );
    _availabilityPreferences = Set<HobbiesAvailabilityPreference>.from(
      prefs.availabilityPreferences,
    );
  }

  HobbiesPreferences _buildDraft() {
    return widget.initialPreferences.copyWith(
      selectedInterestIds: _selectedInterestIds.toList(growable: false),
      experienceLevelsByInterest:
          Map<String, HobbiesInterestExperienceLevel>.unmodifiable(
            _experienceLevels,
          ),
      selectedGoalIds: _selectedGoalIds.toList(growable: false),
      activityPreferences: Set<HobbiesActivityPreference>.unmodifiable(
        _activityPreferences,
      ),
      availabilityPreferences: Set<HobbiesAvailabilityPreference>.unmodifiable(
        _availabilityPreferences,
      ),
    );
  }

  void _handleSave() {
    if (widget.isSaving || widget.saveBlocked) return;
    if (!widget.catalogue.isAcceptedForProduction ||
        widget.onSavePreferences == null) {
      setState(() {
        _bannerNotice =
            'Your interests can be explored here, but saving is unavailable right now.';
      });
      return;
    }
    final next = HobbiesPreferencesPolicy.applySave(
      existing: widget.initialPreferences,
      draft: _buildDraft(),
      catalogue: widget.catalogue,
      expectedRevision: widget.initialPreferences.revision,
    );
    widget.onSavePreferences!(next);
  }

  void _handleSkip() {
    if (widget.onSkipPreferences == null) {
      setState(() {
        _bannerNotice = 'Your preference changes cannot be saved right now.';
      });
      return;
    }
    final skipped = HobbiesPreferencesPolicy.applySkip(
      widget.initialPreferences,
    );
    _syncFromInitial(skipped);
    widget.onSkipPreferences!(skipped);
  }

  void _handleExplicitClear() {
    if (widget.onClearPreferences == null) {
      setState(() {
        _bannerNotice =
            'Explicit clear is unavailable in read-only/disconnected state.';
      });
      return;
    }
    final cleared = HobbiesPreferencesPolicy.applyExplicitClear(
      widget.initialPreferences,
    );
    _syncFromInitial(cleared);
    widget.onClearPreferences!(cleared);
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Interests & Preferences',
      onBack: widget.onBack,
      body: HobbiesAnimatedStateSwitcher(
        isAuthorized:
            widget.screenState != HobbiesPreferencesScreenState.accessDenied,
        child: switch (widget.screenState) {
          HobbiesPreferencesScreenState.loading => const Center(
            key: ValueKey<String>('prefs_loading'),
            child: CircularProgressIndicator(color: HobbiesColors.primary),
          ),
          HobbiesPreferencesScreenState.accessDenied =>
            const HobbiesStatusNoticeCard(
              key: ValueKey<String>('prefs_denied'),
              icon: Icons.lock_outline_rounded,
              iconColor: HobbiesTheme.errorColor,
              title: 'Preferences Access Restricted',
              message:
                  'You do not have permission to view or modify this Hobbies preferences profile.',
            ),
          HobbiesPreferencesScreenState.error => HobbiesStatusNoticeCard(
            key: const ValueKey<String>('prefs_error'),
            icon: Icons.error_outline_rounded,
            iconColor: HobbiesTheme.errorColor,
            title: 'Unable to Load Preferences',
            message:
                widget.errorMessage ??
                'Failed to load your Hobbies preferences. Existing saved data remains unchanged.',
            actionLabel: widget.onRetry != null ? 'Retry' : null,
            onAction: widget.onRetry,
          ),
          HobbiesPreferencesScreenState.unavailable
              when !widget.catalogue.isAcceptedForProduction =>
            _buildContent(isUnavailableNoticeVisible: true),
          HobbiesPreferencesScreenState.unavailable =>
            const HobbiesStatusNoticeCard(
              key: ValueKey<String>('prefs_unavailable'),
              icon: Icons.tune_rounded,
              title: 'Hobbies Preferences Unavailable',
              message:
                  'Your interests can be explored here, but saving is unavailable right now.',
            ),
          HobbiesPreferencesScreenState.ready => _buildContent(
            isUnavailableNoticeVisible:
                !widget.catalogue.isAcceptedForProduction,
          ),
        },
      ),
    );
  }

  Widget _buildContent({required bool isUnavailableNoticeVisible}) {
    final bool canPersist =
        widget.catalogue.isAcceptedForProduction &&
        widget.screenState == HobbiesPreferencesScreenState.ready &&
        widget.onSavePreferences != null &&
        !widget.isSaving &&
        !widget.saveBlocked;

    return AbsorbPointer(
      absorbing: widget.isSaving,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: <Widget>[
          if (widget.isSaving) ...[
            const LinearProgressIndicator(),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Saving preferences…'),
            ),
          ],
          if (widget.saveMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(widget.saveMessage!),
              ),
            ),
          if (widget.onReloadSaved != null)
            OutlinedButton(
              onPressed: widget.onReloadSaved,
              child: const Text('Reload saved preferences'),
            ),
          if (widget.contractFieldsOnly)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Your saved discoverability is preserved. Goals, experience levels, availability and language preferences cannot be changed here yet.',
              ),
            ),
          if (isUnavailableNoticeVisible)
            Container(
              key: const Key('hobbies_preferences_provisional_banner'),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Saving preferences is unavailable',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF92400E),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Explore interests and goals now. You can save your choices when this feature becomes available.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF78350F)),
                  ),
                ],
              ),
            ),
          if (_bannerNotice != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Text(
                _bannerNotice!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: HobbiesTheme.errorColor,
                ),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text(
                    'Hobbies-Only Preferences',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'No minimum selections required. Choose any interests or goals you want, or Skip without losing saved preferences.',
                    style: TextStyle(
                      fontSize: 13,
                      color: HobbiesTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Selected: ${_selectedInterestIds.length} interests • ${_selectedGoalIds.length} goals (Revision ${widget.initialPreferences.revision})',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: HobbiesColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.initialPreferences.retiredPreservedInterestIds.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Preserved Retired Selections (Read-Only)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: widget
                          .initialPreferences
                          .retiredPreservedInterestIds
                          .map(
                            (id) => Chip(
                              label: Text(id),
                              backgroundColor: const Color(0xFFF1F5F9),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Interest Categories',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 8),
          for (final category in widget.catalogue.categories)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      category.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final interest in category.interests)
                          FilterChip(
                            label: Text(interest.label),
                            selected: _selectedInterestIds.contains(
                              interest.id,
                            ),
                            onSelected: interest.isRetired
                                ? null
                                : (selected) {
                                    setState(() {
                                      if (selected) {
                                        _selectedInterestIds.add(interest.id);
                                      } else {
                                        _selectedInterestIds.remove(
                                          interest.id,
                                        );
                                        _experienceLevels.remove(interest.id);
                                      }
                                    });
                                  },
                          ),
                      ],
                    ),
                    if (!widget.contractFieldsOnly)
                      for (final interest in category.interests)
                        if (_selectedInterestIds.contains(interest.id))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    '${interest.label} level (optional):',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: HobbiesTheme.textSecondary,
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child:
                                      DropdownButton<
                                        HobbiesInterestExperienceLevel?
                                      >(
                                        value: _experienceLevels[interest.id],
                                        isExpanded: true,
                                        hint: const Text(
                                          'Optional',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        items:
                                            <
                                              DropdownMenuItem<
                                                HobbiesInterestExperienceLevel?
                                              >
                                            >[
                                              const DropdownMenuItem<
                                                HobbiesInterestExperienceLevel?
                                              >(
                                                value: null,
                                                child: Text(
                                                  'Unspecified',
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                              for (final level
                                                  in HobbiesInterestExperienceLevel
                                                      .values)
                                                DropdownMenuItem<
                                                  HobbiesInterestExperienceLevel?
                                                >(
                                                  value: level,
                                                  child: Text(
                                                    level.label,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                            ],
                                        onChanged: (value) {
                                          setState(() {
                                            if (value == null) {
                                              _experienceLevels.remove(
                                                interest.id,
                                              );
                                            } else {
                                              _experienceLevels[interest.id] =
                                                  value;
                                            }
                                          });
                                        },
                                      ),
                                ),
                              ],
                            ),
                          ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (!widget.contractFieldsOnly) ...[
            const Text(
              'Optional Goals',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final goal in widget.catalogue.goals)
                      FilterChip(
                        label: Text(goal.title),
                        selected: _selectedGoalIds.contains(goal.id),
                        onSelected: goal.isRetired
                            ? null
                            : (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedGoalIds.add(goal.id);
                                  } else {
                                    _selectedGoalIds.remove(goal.id);
                                  }
                                });
                              },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    widget.contractFieldsOnly
                        ? 'Activity style (optional)'
                        : 'Activity Style & Availability (Optional)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final pref in HobbiesActivityPreference.values)
                        FilterChip(
                          label: Text(pref.label),
                          selected: _activityPreferences.contains(pref),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                if (widget.contractFieldsOnly)
                                  _activityPreferences.clear();
                                _activityPreferences.add(pref);
                              } else {
                                _activityPreferences.remove(pref);
                              }
                            });
                          },
                        ),
                      if (!widget.contractFieldsOnly)
                        for (final slot in HobbiesAvailabilityPreference.values)
                          FilterChip(
                            label: Text(slot.label),
                            selected: _availabilityPreferences.contains(slot),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _availabilityPreferences.add(slot);
                                } else {
                                  _availabilityPreferences.remove(slot);
                                }
                              });
                            },
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  key: const Key('hobbies_preferences_save_button'),
                  onPressed: canPersist ? _handleSave : null,
                  child: const Text('Save Preferences'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  key: const Key('hobbies_preferences_skip_button'),
                  onPressed: _handleSkip,
                  child: const Text('Skip (Preserve Saved)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  key: const Key('hobbies_preferences_clear_button'),
                  onPressed: widget.onClearPreferences != null
                      ? _handleExplicitClear
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HobbiesTheme.errorColor,
                  ),
                  child: const Text('Clear All'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
