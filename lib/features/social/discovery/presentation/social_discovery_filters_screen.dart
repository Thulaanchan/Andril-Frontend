import 'package:flutter/material.dart';
import 'social_discovery_scaffold.dart';
import '../../../../app/themes/social/social_prototype_theme.dart';

import '../../../../app/themes/social/social_theme.dart';
import '../../interests_preferences/domain/social_preferences_model.dart';

/// Screen S14: Discovery Filters & Preference Settings (SOC-02).
///
/// Follows M5-FE-S14-UI-01 requirements:
/// - Allows adjusting local discovery criteria: Show Me, Age Range, Maximum Distance,
///   Relationship Goals, and Languages.
/// - Operates on an immutable local draft of [SocialPreferencesModel].
/// - Fails closed: Uses only approved defaults and catalogs from [SocialPreferencesModel].
/// - Enforces adult age boundaries (minAge strictly >= 18).
/// - Provides Apply, Reset, and Cancel actions without claiming server persistence.
/// - Responsive layout down to 320dp and under accessibility text scaling (1.3).
class SocialDiscoveryFiltersScreen extends StatefulWidget {
  final SocialPreferencesModel? initialFilters;
  final ValueChanged<SocialPreferencesModel>? onApply;
  final VoidCallback? onCancel;

  const SocialDiscoveryFiltersScreen({
    super.key,
    this.initialFilters,
    this.onApply,
    this.onCancel,
  });

  @override
  State<SocialDiscoveryFiltersScreen> createState() =>
      _SocialDiscoveryFiltersScreenState();
}

class _SocialDiscoveryFiltersScreenState
    extends State<SocialDiscoveryFiltersScreen> {
  late String _showMe;
  late RangeValues _ageRange;
  late double _distanceKm;
  late Set<String> _selectedGoals;
  late Set<String> _selectedLanguages;

  @override
  void initState() {
    super.initState();
    _initializeFromModel(
        widget.initialFilters ?? const SocialPreferencesModel.empty());
  }

  void _initializeFromModel(SocialPreferencesModel model) {
    _showMe = model.showMe;
    _ageRange = RangeValues(
      model.minAge.toDouble().clamp(18.0, 80.0),
      model.maxAge.toDouble().clamp(18.0, 80.0),
    );
    _distanceKm = model.maxDistanceKm.toDouble().clamp(5.0, 100.0);
    _selectedGoals = Set<String>.of(model.relationshipGoals);
    _selectedLanguages = Set<String>.of(model.languages);
  }

  void _resetToDefaults() {
    setState(() {
      _initializeFromModel(const SocialPreferencesModel.empty());
    });
  }

  SocialPreferencesModel _buildCurrentDraft() {
    return SocialPreferencesModel(
      showMe: _showMe,
      minAge: _ageRange.start.round().clamp(18, 99),
      maxAge: _ageRange.end.round().clamp(18, 99),
      maxDistanceKm: _distanceKm.round().clamp(5, 100),
      relationshipGoals: _selectedGoals,
      languages: _selectedLanguages,
      selectedInterests: widget.initialFilters?.selectedInterests,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SocialDiscoveryScaffold(
      title: 'Discovery Filters',
      subtitle: 'Make discovery work for you.',
      backgroundColor: AndrilSocialColors.cream,
      appBar: AppBar(
        backgroundColor: AndrilSocialColors.cream,
        foregroundColor: SocialPrototypeColors.textPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Close',
          onPressed: widget.onCancel ?? () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Discovery Filters',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: SocialPrototypeColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _resetToDefaults,
            style: TextButton.styleFrom(
              foregroundColor: AndrilSocialColors.royalPurple,
            ),
            child: const Text(
              'Reset',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _prototypeFilterCard(
                        'Age Range',
                        '${_ageRange.start.round()} - ${_ageRange.end.round()}',
                        _buildAgeRangeSlider()),
                    _prototypeFilterCard('Maximum Distance',
                        '${_distanceKm.round()} km', _buildDistanceSlider()),
                    _prototypeFilterCard('Looking For',
                        _selectedGoals.join(', '), _buildRelationshipGoals()),
                    _prototypeFilterCard(
                        'Show Me', _showMe, _buildShowMeSelector()),
                    _prototypeFilterCard('Languages',
                        _selectedLanguages.join(', '), _buildLanguages()),
                  ],
                ),
              ),
            ),
            // Bottom Sticky Apply Button
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    final draft = _buildCurrentDraft();
                    widget.onApply?.call(draft);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AndrilSocialColors.royalPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Apply Filters',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _prototypeFilterCard(String title, String value, Widget control) {
    if (['Looking For', 'Show Me', 'Languages'].contains(title))
      return SocialPrototypeDisclosure(
          title: title, value: value, child: control);
    return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SocialPrototypeColors.borderLight)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildSectionHeader(title, trailing: value),
          const SizedBox(height: 8),
          control
        ]));
  }

  Widget _buildSectionHeader(String title, {String? trailing}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: SocialPrototypeColors.textPrimary,
          ),
        ),
        if (trailing != null)
          Flexible(
              child: Text(
            trailing,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AndrilSocialColors.royalPurple,
            ),
          )),
      ],
    );
  }

  Widget _buildShowMeSelector() {
    return Row(
      children: SocialPreferencesModel.defaultShowMeOptions.map((option) {
        final isSelected = _showMe == option;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: Center(
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : SocialPrototypeColors.textPrimary,
                  ),
                ),
              ),
              selected: isSelected,
              selectedColor: AndrilSocialColors.royalPurple,
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected
                      ? AndrilSocialColors.royalPurple
                      : SocialPrototypeColors.borderLight,
                ),
              ),
              onSelected: (_) {
                setState(() {
                  _showMe = option;
                });
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAgeRangeSlider() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
              thumbColor: SocialPrototypeColors.copperAccent,
              activeTrackColor: AndrilSocialColors.royalPurple,
              inactiveTrackColor: SocialPrototypeColors.borderLight,
              rangeThumbShape:
                  const RoundRangeSliderThumbShape(enabledThumbRadius: 9),
              trackHeight: 4,
              inactiveTickMarkColor: Colors.transparent,
              activeTickMarkColor: Colors.transparent),
          child: RangeSlider(
            values: _ageRange,
            min: 18.0,
            max: 80.0,
            divisions: 62,
            labels: RangeLabels(
              '${_ageRange.start.round()}',
              '${_ageRange.end.round()}',
            ),
            onChanged: (values) {
              setState(() {
                _ageRange = values;
              });
            },
          )),
    );
  }

  Widget _buildDistanceSlider() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: SliderTheme(
          data: SliderTheme.of(context).copyWith(
              thumbColor: SocialPrototypeColors.copperAccent,
              activeTrackColor: AndrilSocialColors.royalPurple,
              inactiveTrackColor: SocialPrototypeColors.borderLight,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
              trackHeight: 4,
              inactiveTickMarkColor: Colors.transparent,
              activeTickMarkColor: Colors.transparent),
          child: Slider(
            value: _distanceKm,
            min: 5.0,
            max: 100.0,
            divisions: 19,
            label: '${_distanceKm.round()} km',
            onChanged: (value) {
              setState(() {
                _distanceKm = value;
              });
            },
          )),
    );
  }

  Widget _buildRelationshipGoals() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: SocialPreferencesModel.defaultRelationshipGoals.map((goal) {
        final isSelected = _selectedGoals.contains(goal);
        return FilterChip(
          label: Text(
            goal,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color:
                  isSelected ? Colors.white : SocialPrototypeColors.textPrimary,
            ),
          ),
          selected: isSelected,
          selectedColor: AndrilSocialColors.royalPurple,
          backgroundColor: Colors.white,
          checkmarkColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(
              color: isSelected
                  ? AndrilSocialColors.royalPurple
                  : SocialPrototypeColors.borderLight,
            ),
          ),
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _selectedGoals.add(goal);
              } else {
                _selectedGoals.remove(goal);
              }
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildLanguages() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: SocialPreferencesModel.defaultLanguages.map((language) {
        final isSelected = _selectedLanguages.contains(language);
        return FilterChip(
          label: Text(
            language,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color:
                  isSelected ? Colors.white : SocialPrototypeColors.textPrimary,
            ),
          ),
          selected: isSelected,
          selectedColor: AndrilSocialColors.royalPurple,
          backgroundColor: Colors.white,
          checkmarkColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(
              color: isSelected
                  ? AndrilSocialColors.royalPurple
                  : SocialPrototypeColors.borderLight,
            ),
          ),
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _selectedLanguages.add(language);
              } else {
                _selectedLanguages.remove(language);
              }
            });
          },
        );
      }).toList(),
    );
  }
}
