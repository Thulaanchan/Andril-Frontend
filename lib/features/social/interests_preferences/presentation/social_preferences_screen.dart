import 'package:andril_mobile/app/themes/social/social_theme.dart';
import 'package:andril_mobile/features/social/interests_preferences/domain/social_preferences_model.dart';
import 'package:flutter/material.dart';

import '../../profile/screens/social_profile_prototype.dart';

/// Screen S03: Social Interests & Preferences.
///
/// Follows M5-FE-S03-SEC-03 and approved Social UI specifications:
/// - Social theme with [SocialWaveBackground] and approved palette tokens:
///   Royal Purple (#330099), Copper (#C47A44), Cream (#FAF7F2).
/// - Interests selection from approved catalog with duplicate prevention.
/// - Discovery criteria: age range (18–99), maximum distance, relationship goals, languages, and showMe.
/// - Defensively immutable preference state updates.
/// - Guards against repeated or stale asynchronous submissions.
/// - Distinguishes local draft progression from verified persistence.
/// - Excludes Personality Test controls.
class SocialPreferencesScreen extends StatefulWidget {
  final SocialPreferencesModel? initialPreferences;
  final List<SocialInterestItem>? interestCatalog;
  final VoidCallback? onBack;
  final ValueChanged<SocialPreferencesModel>? onContinue;
  final Future<bool> Function(SocialPreferencesModel preferences)? onSave;
  final String? initialErrorMessage;
  final String? initialStatusMessage;
  final bool interestsOnly;
  final VoidCallback? onOpenMatchingPreferences;

  const SocialPreferencesScreen({
    super.key,
    this.initialPreferences,
    this.interestCatalog,
    this.onBack,
    this.onContinue,
    this.onSave,
    this.initialErrorMessage,
    this.initialStatusMessage,
    this.interestsOnly = false,
    this.onOpenMatchingPreferences,
  });

  /// Default approved Social interests catalog items.
  static const List<SocialInterestItem> defaultSocialInterests = [
    SocialInterestItem(id: 'music', label: 'Music & Concerts'),
    SocialInterestItem(id: 'coffee', label: 'Coffee & Cafes'),
    SocialInterestItem(id: 'travel', label: 'Travel & Exploring'),
    SocialInterestItem(id: 'fitness', label: 'Fitness & Wellness'),
    SocialInterestItem(id: 'photography', label: 'Photography'),
    SocialInterestItem(id: 'reading', label: 'Books & Literature'),
    SocialInterestItem(id: 'art', label: 'Art & Design'),
    SocialInterestItem(id: 'tech', label: 'Tech & Startups'),
    SocialInterestItem(id: 'gaming', label: 'Board Games & Gaming'),
    SocialInterestItem(id: 'food', label: 'Food & Cooking'),
  ];

  @override
  State<SocialPreferencesScreen> createState() =>
      _SocialPreferencesScreenState();
}

class _SocialPreferencesScreenState extends State<SocialPreferencesScreen> {
  late SocialPreferencesModel _preferences;
  bool _isLoading = false;
  int _submitGeneration = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _preferences = widget.initialPreferences ?? SocialPreferencesModel();
    _errorMessage = widget.initialErrorMessage;
  }

  List<SocialInterestItem> get _catalog =>
      widget.interestCatalog ??
      (widget.interestsOnly
          ? const <SocialInterestItem>[]
          : SocialPreferencesScreen.defaultSocialInterests);

  void _toggleInterest(String id) {
    if (_isLoading) return;
    setState(() {
      _preferences = _preferences.toggleInterest(id);
      _errorMessage = null;
    });
  }

  void _toggleGoal(String goal) {
    if (_isLoading) return;
    setState(() {
      _preferences = _preferences.toggleRelationshipGoal(goal);
    });
  }

  void _toggleLanguage(String lang) {
    if (_isLoading) return;
    setState(() {
      _preferences = _preferences.toggleLanguage(lang);
    });
  }

  void _updateAgeRange(RangeValues values) {
    if (_isLoading) return;
    setState(() {
      _preferences = _preferences.copyWith(
        minAge: values.start.round(),
        maxAge: values.end.round(),
      );
    });
  }

  void _updateDistance(double distance) {
    if (_isLoading) return;
    setState(() {
      _preferences = _preferences.copyWith(maxDistanceKm: distance.round());
    });
  }

  void _updateShowMe(String value) {
    if (_isLoading) return;
    setState(() {
      _preferences = _preferences.copyWith(showMe: value);
    });
  }

  Future<void> _handleContinue() async {
    if (!_canSubmit) return;

    if (widget.onSave != null) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final currentGen = ++_submitGeneration;
      try {
        final success = await widget.onSave!(_preferences);
        if (!mounted || currentGen != _submitGeneration) return;
        if (success) {
          setState(() {
            _isLoading = false;
          });
          widget.onContinue?.call(_preferences);
        } else {
          setState(() {
            _isLoading = false;
            _errorMessage =
                widget.interestsOnly
                    ? 'Interests could not be confirmed. Reload before trying again.'
                    : 'Preferences could not be saved. This service is unavailable right now.';
          });
        }
      } catch (_) {
        if (!mounted || currentGen != _submitGeneration) return;
        setState(() {
          _isLoading = false;
          _errorMessage = 'An unexpected error occurred.';
        });
      }
    } else {
      widget.onContinue?.call(_preferences);
    }
  }

  @override
  void dispose() {
    _submitGeneration++;
    super.dispose();
  }

  bool get _canSubmit => !_isLoading &&
      (widget.interestsOnly
          ? widget.interestCatalog != null &&
              widget.interestCatalog!.isNotEmpty &&
              widget.onSave != null
          : _preferences.isValid);

  @override
  Widget build(BuildContext context) {
    final canSubmit = _canSubmit;

    return SocialProfileSetupFrame(
      preferences: true,
      onBack: widget.onBack,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 6.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_errorMessage != null) _buildErrorBanner(_errorMessage!),
            if (widget.initialStatusMessage != null)
              Text(widget.initialStatusMessage!),
            if (widget.interestsOnly) ...[
              Text(
                widget.onOpenMatchingPreferences == null
                    ? 'Save Social interests only. Other preferences are not yet available here.'
                    : 'Save interests and matching preferences separately.',
              ),
              if (widget.onOpenMatchingPreferences != null)
                OutlinedButton(
                  key: const Key('openMatchingPreferences'),
                  onPressed: _isLoading ? null : widget.onOpenMatchingPreferences,
                  child: const Text('Edit Matching Preferences'),
                ),
            ] else ...[
              _buildAgeSection(),
              const SizedBox(height: 24.0),
              _buildDistanceSection(),
              const SizedBox(height: 24.0),
              _buildRelationshipGoalsSection(),
              const SizedBox(height: 24.0),
              _buildLanguagesSection(),
              const SizedBox(height: 24.0),
              _buildShowMeSection(),
              const SizedBox(height: 32.0),
            ],
            _buildInterestsSection(),
            const SizedBox(height: 24),
            _buildContinueButton(canSubmit),
            const SizedBox(height: 24.0),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.red.shade400),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: Colors.red.shade700),
          const SizedBox(width: 10.0),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: Colors.red.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInterestsSection() {
    final catalog = _catalog;
    final selectedCount = _preferences.selectedInterests.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              widget.interestsOnly ? 'Social Interests' : 'Social Interests *',
              style: const TextStyle(
                fontSize: 15.0,
                fontWeight: FontWeight.w800,
                color: SocialPrototypeColors.s01Purple,
              ),
            ),
            Text(
              '$selectedCount selected',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: selectedCount > 0
                    ? AndrilSocialColors.royalPurple
                    : Colors.black54,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4.0),
        const Text(
          'Choose what you enjoy to find like-minded people on Social.',
          style: TextStyle(fontSize: 12.0, color: Colors.black54),
        ),
        const SizedBox(height: 12.0),
        if (catalog.isEmpty)
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: AndrilSocialColors.canvasCream,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: AndrilSocialColors.border),
            ),
            child: const Center(
              child: Text(
                'No interests available currently.',
                style: TextStyle(fontSize: 13.0, color: Colors.black54),
              ),
            ),
          )
        else
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: catalog.map((item) {
              final isSelected = _preferences.isInterestSelected(item.id);
              return FilterChip(
                key: Key('interestChip_${item.id}'),
                label: Text(item.label),
                selected: isSelected,
                onSelected: (_) => _toggleInterest(item.id),
                selectedColor: SocialPrototypeColors.lavenderTint,
                backgroundColor: Colors.white,
                checkmarkColor: SocialPrototypeColors.primaryPurple,
                labelStyle: TextStyle(
                  fontSize: 13.0,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: SocialPrototypeColors.s01Purple,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                  side: BorderSide(
                    color: isSelected
                        ? AndrilSocialColors.royalPurple
                        : AndrilSocialColors.border,
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildAgeSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Preferred Age Range',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: SocialPrototypeColors.s01Purple,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Set the age range for people you would like to discover.',
            style: TextStyle(
              fontSize: 13,
              color: SocialPrototypeColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          SocialProfileSurface(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              children: [
                RangeSlider(
                  values: RangeValues(
                    _preferences.minAge.toDouble(),
                    _preferences.maxAge.toDouble(),
                  ),
                  min: 18,
                  max: 99,
                  divisions: 81,
                  onChanged: _isLoading ? null : _updateAgeRange,
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        '${_preferences.minAge} years',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${_preferences.maxAge} years',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
  Widget _buildDistanceSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Maximum Distance',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: SocialPrototypeColors.s01Purple,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'How far away should suggested people be?',
            style: TextStyle(
              fontSize: 13,
              color: SocialPrototypeColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          SocialProfileSurface(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              children: [
                Slider(
                  value: _preferences.maxDistanceKm.toDouble(),
                  min: 5,
                  max: 200,
                  divisions: 39,
                  onChanged: _isLoading ? null : _updateDistance,
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      const Text(
                        '0 km',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${_preferences.maxDistanceKm} km',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _buildRelationshipGoalsSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Relationship Goals',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: SocialPrototypeColors.s01Purple,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Select what you are looking for on Andril Social.',
            style: TextStyle(
              fontSize: 13,
              color: SocialPrototypeColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              for (final goal
                  in SocialPreferencesModel.defaultRelationshipGoals)
                SocialProfileChoice(
                  key: Key('goalChip_$goal'),
                  label: goal,
                  selected: _preferences.relationshipGoals.contains(goal),
                  onTap: _isLoading ? null : () => _toggleGoal(goal),
                ),
            ],
          ),
        ],
      );
  Widget _buildLanguagesSection() => LayoutBuilder(
        builder: (context, constraints) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Preferred Languages',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: SocialPrototypeColors.s01Purple,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              "Select the languages you're comfortable communicating in.",
              style: TextStyle(
                fontSize: 13,
                color: SocialPrototypeColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                for (final language in SocialPreferencesModel.defaultLanguages)
                  SizedBox(
                    width: (constraints.maxWidth - 12) / 2,
                    child: SocialProfileChoice(
                      key: Key('langChip_$language'),
                      label: language,
                      selected: _preferences.languages.contains(language),
                      onTap:
                          _isLoading ? null : () => _toggleLanguage(language),
                      expand: true,
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
  Widget _buildShowMeSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Show Me',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: SocialPrototypeColors.s01Purple,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Choose which profiles you want to see.',
            style: TextStyle(
              fontSize: 13,
              color: SocialPrototypeColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final option in SocialPreferencesModel.defaultShowMeOptions)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: option ==
                              SocialPreferencesModel.defaultShowMeOptions.last
                          ? 0
                          : 10,
                    ),
                    child: SocialProfileChoice(
                      key: Key('showMeChip_$option'),
                      label: option,
                      selected: _preferences.showMe == option,
                      onTap: _isLoading ? null : () => _updateShowMe(option),
                      expand: true,
                    ),
                  ),
                ),
            ],
          ),
        ],
      );

  Widget _buildContinueButton(bool canSubmit) {
    return ElevatedButton(
      key: const Key('continueButton'),
      onPressed: canSubmit ? _handleContinue : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: SocialPrototypeColors.s01Purple,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AndrilSocialColors.border,
        disabledForegroundColor: Colors.black26,
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999.0),
        ),
        elevation: 0,
      ),
      child: _isLoading
          ? const SizedBox(
              width: 20.0,
              height: 20.0,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                color: Colors.white,
              ),
            )
          : Text(
              widget.interestsOnly ? 'Save Interests' : 'Save & Continue',
              style: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.w700),
            ),
    );
  }
}
