import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';

/// Hobbies-specific visual entry. Access decisions remain in the router.
class HobbiesWelcomeScreen extends StatelessWidget {
  const HobbiesWelcomeScreen({
    super.key,
    required this.onContinue,
    required this.canEnter,
  });

  static const heroAsset =
      'assets/images/shared_core/onboarding/10 Choose_Modules_No_Logo_1440x3120/hobbies.png';
  static const logoAsset = 'assets/branding/andril_black_logo.png';

  final VoidCallback onContinue;
  final bool canEnter;

  @override
  Widget build(BuildContext context) => AndrilHobbiesScaffold(
        showWave: false,
        body: LayoutBuilder(builder: (context, constraints) {
          return SingleChildScrollView(
            key: const Key('hobbies_welcome_scroll'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    const SizedBox(height: 28),
                    const Text(
                      'Explore your passions',
                      style: TextStyle(
                        color: HobbiesTheme.textDark,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 48,
                      height: 4,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: HobbiesColors.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Meet people with shared interests, create together and discover new places.',
                      style: TextStyle(
                        color: HobbiesTheme.textSecondary,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: AspectRatio(
                        aspectRatio: 1.9,
                        child: Image.asset(
                          heroAsset,
                          fit: BoxFit.cover,
                          semanticLabel:
                              'Camera, guitar, painting tools and plants representing Hobbies',
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _featureList(),
                    const SizedBox(height: 20),
                    FilledButton(
                      key: const Key('hobbies_welcome_continue_button'),
                      onPressed: onContinue,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF087D3D),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(canEnter
                          ? 'Enter Hobbies'
                          : 'View Hobbies access requirements'),
                    ),
                    const SizedBox(height: 16),
                    _privacyNote(),
                  ],
                ),
              ),
            ),
          );
        }),
      );

  Widget _header() => Row(children: [
        Image.asset(
          logoAsset,
          height: 42,
          width: 42,
          fit: BoxFit.contain,
          semanticLabel: 'Andril',
        ),
        const SizedBox(width: 8),
        const Expanded(
          child: Text('Andril',
              style: TextStyle(
                  color: HobbiesTheme.textDark,
                  fontSize: 25,
                  fontWeight: FontWeight.w800)),
        ),
        const Text('HOBBIES',
            style: TextStyle(
                color: Color(0xFF087D3D),
                fontSize: 12,
                letterSpacing: 2,
                fontWeight: FontWeight.w800)),
      ]);

  Widget _featureList() => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFCEE9D8)),
        ),
        child: const Column(children: [
          _WelcomeFeature(
              icon: Icons.groups_outlined,
              title: 'Find your community',
              subtitle: 'Connect through shared interests and Clubs.'),
          Divider(height: 1, indent: 16, endIndent: 16),
          _WelcomeFeature(
              icon: Icons.photo_library_outlined,
              title: 'Share your photos',
              subtitle: 'Keep your Hobbies gallery in one place.'),
          Divider(height: 1, indent: 16, endIndent: 16),
          _WelcomeFeature(
              icon: Icons.place_outlined,
              title: 'Discover new places',
              subtitle: 'Explore Andril Map and eligible contributions.'),
        ]),
      );

  Widget _privacyNote() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFDDF4E6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(children: [
          Icon(Icons.verified_user_outlined, color: Color(0xFF087D3D)),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your Hobbies identity stays separate. You choose what others can see.',
              style: TextStyle(
                color: HobbiesTheme.textDark,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ]),
      );
}

class _WelcomeFeature extends StatelessWidget {
  const _WelcomeFeature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFDDF4E6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF087D3D)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: HobbiesTheme.textDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        color: HobbiesTheme.textSecondary, fontSize: 13)),
              ],
            ),
          ),
        ]),
      );
}
