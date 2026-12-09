import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../../home/widgets/social_prototype_navigation.dart';

/// Shared Social 2.0 presentation frame for the relationship screens.
class SocialRelationshipPrototypeScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget body;
  final List<Widget> actions;
  final int currentNavigationIndex;
  final ValueChanged<int>? onNavigate;

  const SocialRelationshipPrototypeScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.body,
    this.actions = const [],
    this.currentNavigationIndex = 2,
    this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: SocialPrototypeTheme.lightTheme,
      child: Scaffold(
        backgroundColor: SocialPrototypeColors.creamBackground,
        body: SocialPrototypeBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 60,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/profile/social_black_logo.png',
                          height: 32,
                          semanticLabel: 'ANDRIL',
                        ),
                        const Spacer(),
                        Semantics(
                          hidden: true,
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: SocialPrototypeColors.textPrimary,
                            size: 26,
                          ),
                        ),
                        ...actions,
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: SocialPrototypeTypography.displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: SocialPrototypeTypography.body,
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SocialPrototypeNavigation(
          currentIndex: currentNavigationIndex,
          onTap: onNavigate ?? (_) {},
        ),
      ),
    );
  }
}

/// Rounded white panel used by Social relationship source cards.
class SocialRelationshipPrototypeCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SocialRelationshipPrototypeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SocialPrototypeColors.cardSurface,
        borderRadius: BorderRadius.circular(SocialPrototypeDimens.radiusCard),
        border: Border.all(color: SocialPrototypeColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: SocialPrototypeColors.textPrimary.withValues(alpha: .045),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: padding,
      child: child,
    );
  }
}

/// A profile image is rendered only from the relationship's existing authorized URL.
class SocialRelationshipAvatar extends StatelessWidget {
  final String? photoUrl;
  final double size;
  final String semanticLabel;

  const SocialRelationshipAvatar({
    super.key,
    required this.photoUrl,
    required this.size,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: SocialPrototypeColors.lavenderTint,
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_outline_rounded,
        color: SocialPrototypeColors.primaryPurple,
      ),
    );

    return Semantics(
      label: semanticLabel,
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: size,
          height: size,
          child: photoUrl == null
              ? fallback
              : Image.network(
                  photoUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => fallback,
                ),
        ),
      ),
    );
  }
}
