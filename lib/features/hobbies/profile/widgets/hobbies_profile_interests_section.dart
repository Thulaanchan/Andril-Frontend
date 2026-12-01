import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_profile.dart';

/// Displays Hobbies-specific interests and CF-02 preference summaries.
///
/// Renders empty advisories cleanly when interests or preferences are absent
/// rather than fabricating placeholder hobbies. Updating preferences delegates
/// strictly to [onEditPreferencesTap] and stays disabled until wired.
class HobbiesProfileInterestsSection extends StatelessWidget {
  final HobbiesProfile profile;
  final VoidCallback? onEditPreferencesTap;

  const HobbiesProfileInterestsSection({
    super.key,
    required this.profile,
    this.onEditPreferencesTap,
  });

  static const Color _emeraldDark = Color(0xFF064E3B);
  static const Color _borderColor = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final bool hasInterests = profile.interests.isNotEmpty;
    final bool hasPreferences = profile.preferredLanguages.isNotEmpty ||
        profile.preferredAvailability != null ||
        profile.preferenceTags.isNotEmpty ||
        profile.skillLevel != null ||
        profile.weeklyGoalSummary != null;

    return Semantics(
      container: true,
      label: 'Hobbies interests and preferences section',
      child: Container(
        key: const Key('hobbies_profile_interests_section'),
        width: double.infinity,
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.0),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(
                  Icons.interests_outlined,
                  size: 18.0,
                  color: _emeraldDark,
                ),
                SizedBox(width: 8.0),
                Expanded(
                  child: Text(
                    'Interests & Preferences',
                    style: TextStyle(
                      fontSize: 15.0,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            const Text(
              'Selected Hobbies',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 8.0),
            if (hasInterests)
              Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                children: profile.interests
                    .map(
                      (String interest) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10.0,
                          vertical: 5.0,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6FAF4),
                          borderRadius: BorderRadius.circular(18.0),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: Text(
                          interest,
                          style: const TextStyle(
                            fontSize: 12.0,
                            fontWeight: FontWeight.w700,
                            color: _emeraldDark,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              )
            else
              const Text(
                'No Hobbies interests added yet.',
                key: Key('hobbies_profile_interests_empty'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            const Divider(height: 22.0, color: _borderColor),
            const Text(
              'Hobbies Preferences',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 8.0),
            if (hasPreferences) ...<Widget>[
              if (profile.preferredAvailability != null)
                _buildPreferenceLine(
                  icon: Icons.schedule_rounded,
                  label: 'Availability',
                  value: profile.preferredAvailability!,
                ),
              if (profile.preferredLanguages.isNotEmpty)
                _buildPreferenceLine(
                  icon: Icons.translate_rounded,
                  label: 'Languages',
                  value: profile.preferredLanguages.join(', '),
                ),
              if (profile.preferenceTags.isNotEmpty) ...<Widget>[
                const SizedBox(height: 4.0),
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: profile.preferenceTags
                      .map(
                        (String tag) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12.0),
                            border: Border.all(color: _borderColor),
                          ),
                          child: Text(
                            tag,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: HobbiesTheme.textDark,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ] else
              const Text(
                'No Hobbies preferences configured yet.',
                key: Key('hobbies_profile_preferences_empty'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            const SizedBox(height: 12.0),
            SizedBox(
              width: double.infinity,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48.0),
                child: OutlinedButton.icon(
                  key: const Key('hobbies_profile_preferences_button'),
                  onPressed: onEditPreferencesTap,
                  icon: const Icon(Icons.tune_rounded, size: 18.0),
                  label: Text(
                    onEditPreferencesTap != null
                        ? 'Update Interests & Preferences'
                        : 'Preferences Sync Pending',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: onEditPreferencesTap != null
                        ? _emeraldDark
                        : HobbiesTheme.textSecondary,
                    side: BorderSide(
                      color: onEditPreferencesTap != null
                          ? const Color(0xFF0D9488)
                          : _borderColor,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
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

  Widget _buildPreferenceLine({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 15.0, color: _emeraldDark),
          const SizedBox(width: 8.0),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textDark,
                ),
                children: <TextSpan>[
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text: value,
                    style: const TextStyle(color: HobbiesTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
