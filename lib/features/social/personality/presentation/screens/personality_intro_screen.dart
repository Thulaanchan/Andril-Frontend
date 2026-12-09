import 'package:flutter/material.dart';
import '../../../profile/screens/social_profile_prototype.dart';

/// Presentation screen introducing the optional Personality Questionnaire.
///
/// The illustration and content hierarchy follow the original Social 2.0 S04
/// prototype. The screen remains presentation-only: starting and skipping are
/// delegated to the existing callbacks.
class PersonalityIntroScreen extends StatelessWidget {
  final VoidCallback onStart;
  final VoidCallback onSkip;
  final VoidCallback? onRecordSkip;

  const PersonalityIntroScreen({
    super.key,
    required this.onStart,
    required this.onSkip,
    this.onRecordSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: SocialProfilePresentation.theme,
      child: Scaffold(
        backgroundColor: SocialPrototypeColors.creamBackground,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _IntroTopBar(onBack: onSkip),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _IntroHeading(),
                      const SizedBox(height: 10),
                      const _PersonalityHero(),
                      const SizedBox(height: 12),
                      const _TopicGrid(),
                      const SizedBox(height: 16),
                      const _PrivacyCard(),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          key: const Key('start_quiz_button'),
                          onPressed: onStart,
                          style: FilledButton.styleFrom(
                            backgroundColor: SocialPrototypeColors.s01Purple,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Start Personality Quiz'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          key: const Key('skip_quiz_button'),
                          onPressed: onSkip,
                          style: TextButton.styleFrom(
                            foregroundColor: SocialPrototypeColors.s01Purple,
                            minimumSize: const Size(48, 48),
                          ),
                          child: const Text('Skip for Now'),
                        ),
                      ),
                      if (onRecordSkip != null)
                        Center(
                          child: TextButton(
                            key: const Key('record_quiz_skip_button'),
                            onPressed: onRecordSkip,
                            child: const Text('Record a skipped response'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(
                height: 44,
                width: double.infinity,
                child: CustomPaint(painter: SocialSetupWavesPainter()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroTopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _IntroTopBar({required this.onBack});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 20, 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 22,
                color: SocialPrototypeColors.s01Purple,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/branding/andril_black_logo.png',
                  height: 24,
                  semanticLabel: 'Andril logo',
                ),
                const SizedBox(width: 6),
                const Text(
                  'Andril',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: SocialPrototypeColors.s01Purple,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
            Semantics(
              label: 'Social community',
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFCDCC7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.groups_rounded,
                        size: 22,
                        color: SocialPrototypeColors.copperAccent,
                      ),
                    ),
                    Positioned(
                      left: -4,
                      bottom: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 3),
                        decoration: BoxDecoration(
                          color: SocialPrototypeColors.s01Purple,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.more_horiz,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class _IntroHeading extends StatelessWidget {
  const _IntroHeading();

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Discover Your\n',
                  style: TextStyle(color: SocialPrototypeColors.s01Purple),
                ),
                TextSpan(
                  text: 'Personality',
                  style: TextStyle(color: SocialPrototypeColors.copperAccent),
                ),
              ],
            ),
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'A short, optional quiz to understand your style, preferences and how you connect with others.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF231A5E),
                  fontSize: 15,
                  height: 1.4,
                ),
          ),
        ],
      );
}

class _PersonalityHero extends StatelessWidget {
  const _PersonalityHero();

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final height = (width * .52).clamp(150.0, 220.0);
    return Center(
      child: SizedBox(
        height: height,
        child: Image.asset(
          'assets/images/social/personality/s04_hero_crop.png',
          fit: BoxFit.contain,
          semanticLabel:
              'Two profiles connecting through a heart-shaped puzzle',
          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _TopicGrid extends StatelessWidget {
  const _TopicGrid();

  static const _topics = <({
    String title,
    String description,
    IconData icon,
    Color iconColor,
    Color fill
  })>[
    (
      title: 'Communication',
      description: 'How you express and share',
      icon: Icons.chat_bubble_outline_rounded,
      iconColor: SocialPrototypeColors.copperAccent,
      fill: Color(0xFFFFF0E6),
    ),
    (
      title: 'Social Energy',
      description: 'How you connect with people',
      icon: Icons.groups_rounded,
      iconColor: SocialPrototypeColors.copperAccent,
      fill: Color(0xFFFFF0E6),
    ),
    (
      title: 'Planning Style',
      description: 'How you plan and spend time',
      icon: Icons.calendar_month_rounded,
      iconColor: SocialPrototypeColors.copperAccent,
      fill: Color(0xFFFFF0E6),
    ),
    (
      title: 'Personal Space',
      description: 'How you balance closeness and space',
      icon: Icons.spa_outlined,
      iconColor: Color(0xFF46A76A),
      fill: Color(0xFFEAF7ED),
    ),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = (constraints.maxWidth - 10) / 2;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _topics
                .map((topic) => SizedBox(
                      width: cardWidth,
                      child: _TopicCard(topic: topic),
                    ))
                .toList(),
          );
        },
      );
}

class _TopicCard extends StatelessWidget {
  final ({
    String title,
    String description,
    IconData icon,
    Color iconColor,
    Color fill
  }) topic;
  const _TopicCard({required this.topic});

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF0EAE1), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: topic.fill,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(topic.icon, color: topic.iconColor, size: 20),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: SocialPrototypeColors.s01Purple,
                      letterSpacing: -.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    topic.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.2,
                      color: SocialPrototypeColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF2FB),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEFE3F2), width: 1.2),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Color(0xFFFBE4D5),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_rounded,
                size: 24,
                color: SocialPrototypeColors.copperAccent,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Private & Secure',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: SocialPrototypeColors.s01Purple,
                      letterSpacing: -.2,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Your answers are only used to suggest more compatible people. They are not shown to others.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: Color(0xFF3E2D5E),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
