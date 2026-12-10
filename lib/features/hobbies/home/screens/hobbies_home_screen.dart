import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../widgets/hobbies_app_header.dart';
import '../widgets/hobbies_gallery_entry_card.dart';
import '../widgets/hobbies_hero_banner.dart';
import '../widgets/hobbies_quick_actions_grid.dart';
import '../widgets/hobbies_recommended_people.dart';
import '../widgets/hobbies_xp_card.dart';

/// Available presentation states for the complete [HobbiesHomeScreen].
enum HobbiesHomeScreenState {
  /// Default/uninitialized state where dynamic balances are unavailable.
  unavailable,

  /// Asynchronously loading screen data.
  loading,

  /// Ready state rendering the populated Hobbies Home dashboard.
  ready,

  /// Error state when dashboard data fails to load.
  error,

  /// Access denied when user discovery or module permission is restricted.
  accessDenied,
}

/// Complete standalone Hobbies Home Screen assembling all verified Hobbies components.
///
/// Implements checkpoint M3-CP-03C under ANDRIL BRD v2.4-R1 (CF-03, CF-04, CF-09, CF-10, CF-11, HOB-01, HOB-04):
/// - Reuses existing approved [AndrilHobbiesScaffold] with organic teal wave background.
/// - Vertical Section Order:
///   1. [HobbiesAppHeader] (Masthead, ANDRIL logo, Hobbies pill, Notification Bell).
///   2. [HobbiesHeroBanner] (Carousel with Slide 1 Explore, Slide 2 Map & Flight Points, Slide 3 Gallery).
///   3. [HobbiesXpCard] (XP progress bar, Level badge, milestone targets).
///   4. "Explore your Hobbies world" section heading and [HobbiesQuickActionsGrid].
///   5. [HobbiesRecommendedPeople] (Privacy-hardened creator discovery).
///   6. [HobbiesGalleryEntryCard] (Dedicated HOB-01 Gallery entry point).
/// - Flight Points segregation: Displayed in [HobbiesHeroBanner], strictly separated from XP and coins.
/// - Gallery callback consistency: All three Gallery entry points delegate to the same injected [onGalleryTap].
/// - Presentation-only: Zero direct backend calls, zero fabricated defaults, fail-closed privacy.
class HobbiesHomeScreen extends StatelessWidget {
  final bool useReferenceArtwork;

  /// Overall presentation state of the screen.
  final HobbiesHomeScreenState state;

  /// Optional error message displayed when [state] is [HobbiesHomeScreenState.error].
  final String? errorMessage;

  /// Optional callback invoked when the user activates the retry button in [HobbiesHomeScreenState.error].
  final VoidCallback? onRetry;

  /// Optional unread notifications count displayed on the header bell badge.
  final int? unreadNotificationsCount;

  /// Callback invoked when the user activates the notification bell.
  final VoidCallback? onNotificationTap;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onSafetyTap;
  final VoidCallback? onIntegrationsTap;
  final VoidCallback? onRecommendationPreferencesTap;

  /// Current user Flight Points balance (displayed in Hero Banner Slide 2).
  final int? flightPoints;

  /// Callback invoked when the user activates Explore CTAs (Hero Banner Slide 1 & Explore section).
  final VoidCallback? onExploreTap;

  /// Callback invoked when the user activates Andril Map CTAs (Hero Banner Slide 2 & Quick Actions Grid).
  final VoidCallback? onMapTap;

  /// Current earned Hobbies XP points (displayed in XP Card).
  final int? currentXp;

  /// Target Hobbies XP points for the next level milestone (displayed in XP Card).
  final int? targetXp;

  /// Current user level in Hobbies (displayed in XP Card).
  final int? level;

  /// Callback invoked when the user activates the XP Card.
  final VoidCallback? onXpTap;

  /// Callback invoked when the user activates the Connections card in Quick Actions Grid.
  final VoidCallback? onConnectionsTap;

  /// Shared callback invoked when the user activates any Gallery entry point:
  /// - Quick Actions Grid: [Key('hobbies_home_gallery_card')]
  /// - Hero Banner Slide 3 CTA: [Key('hobbies_hero_banner_gallery_btn')]
  /// - Dedicated Gallery Card: [Key('hobbies_home_gallery_entry_card')]
  final VoidCallback? onGalleryTap;

  /// Callback invoked when the user activates the Diary card in Quick Actions Grid.
  final VoidCallback? onDiaryTap;

  /// Presentation state for the Recommended People section.
  final HobbiesRecommendedState recommendationsState;

  /// Authorized recommended people profiles.
  final List<HobbiesRecommendedPerson>? recommendedPeople;

  /// Optional error message for the Recommended People section.
  final String? recommendationsErrorMessage;

  /// Callback invoked when the user activates 'See all' in Recommended People.
  final VoidCallback? onSeeAllRecommendationsTap;

  /// Callback invoked when the user selects a recommended person card, passing their opaque id.
  final ValueChanged<String>? onPersonTap;

  /// Callback invoked when the user activates retry in the Recommended People section.
  final VoidCallback? onRecommendationRetry;

  /// Optional [ScrollController] attached to the primary vertical scrolling view.
  final ScrollController? scrollController;

  /// Callback invoked when the user selects a bottom navigation tab destination.
  ///
  /// Reselecting [currentNavTab] or selecting an unavailable tab will not invoke this callback.
  final ValueChanged<HobbiesNavTab>? onNavTabSelected;

  /// Currently selected navigation destination tab in [HobbiesBottomNavBar].
  final HobbiesNavTab currentNavTab;

  /// Set of available/enabled navigation destinations for [HobbiesBottomNavBar].
  ///
  /// Defaults to `{HobbiesNavTab.home}` where Home is the only active destination.
  final Set<HobbiesNavTab> availableNavTabs;

  /// Creates a [HobbiesHomeScreen].
  const HobbiesHomeScreen({
    super.key,
    this.useReferenceArtwork = false,
    this.state = HobbiesHomeScreenState.ready,
    this.errorMessage,
    this.onRetry,
    this.unreadNotificationsCount,
    this.onNotificationTap,
    this.onSettingsTap,
    this.onSafetyTap,
    this.onIntegrationsTap,
    this.onRecommendationPreferencesTap,
    this.flightPoints,
    this.onExploreTap,
    this.onMapTap,
    this.currentXp,
    this.targetXp,
    this.level,
    this.onXpTap,
    this.onConnectionsTap,
    this.onGalleryTap,
    this.onDiaryTap,
    this.recommendationsState = HobbiesRecommendedState.ready,
    this.recommendedPeople,
    this.recommendationsErrorMessage,
    this.onSeeAllRecommendationsTap,
    this.onPersonTap,
    this.onRecommendationRetry,
    this.scrollController,
    this.onNavTabSelected,
    this.currentNavTab = HobbiesNavTab.home,
    this.availableNavTabs = const <HobbiesNavTab>{HobbiesNavTab.home},
  });

  @override
  Widget build(BuildContext context) {
    // Show bottom navigation bar only when the user has authorized access to Home
    // (ready, unavailable, or loading). In error or accessDenied states, or if
    // screen is unmounted, navigation bar is withheld for fail-closed privacy.
    final bool showNavBar =
        state == HobbiesHomeScreenState.ready ||
        state == HobbiesHomeScreenState.unavailable ||
        state == HobbiesHomeScreenState.loading;

    return AndrilHobbiesScaffold(
      showWave: true,
      bottomNavigationBar: showNavBar
          ? HobbiesBottomNavBar(
              currentTab: currentNavTab,
              onTabSelected: onNavTabSelected,
              availableTabs: availableNavTabs,
            )
          : null,
      body: _buildBodyByState(context),
    );
  }

  Widget _buildBodyByState(BuildContext context) {
    switch (state) {
      case HobbiesHomeScreenState.loading:
        return _buildLoadingState();

      case HobbiesHomeScreenState.error:
        return _buildErrorState(context);

      case HobbiesHomeScreenState.accessDenied:
        return _buildAccessDeniedState(context);

      case HobbiesHomeScreenState.unavailable:
        return _buildDashboard(context, isUnavailable: true);

      case HobbiesHomeScreenState.ready:
        return _buildDashboard(context, isUnavailable: false);
    }
  }

  Widget _buildDashboard(BuildContext context, {required bool isUnavailable}) {
    final int? effectiveNotifications = isUnavailable
        ? null
        : unreadNotificationsCount;
    final int? effectiveFp = isUnavailable ? null : flightPoints;
    final int? effectiveCurrentXp = isUnavailable ? null : currentXp;
    final int? effectiveTargetXp = isUnavailable ? null : targetXp;
    final int? effectiveLevel = isUnavailable ? null : level;
    final HobbiesRecommendedState effectiveRecState = isUnavailable
        ? HobbiesRecommendedState.unavailable
        : recommendationsState;
    final List<HobbiesRecommendedPerson>? effectivePeople = isUnavailable
        ? null
        : recommendedPeople;

    return SingleChildScrollView(
      key: const Key('hobbies_home_primary_scroll_view'),
      controller: scrollController,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // 1. Branded App Header (reusing scaffold wave header)
          HobbiesAppHeader(
            onSettingsTap: onSettingsTap,
            useDarkForeground: true,
            unreadNotificationsCount: effectiveNotifications,
            onNotificationTap: onNotificationTap,
          ),
          const SizedBox(height: 10.0),

          // Main Screen Content Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (useReferenceArtwork) ...<Widget>[
                  const Text(
                    'Hobbies home',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B392F),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(width: 34, height: 3, color: HobbiesColors.primary),
                  const SizedBox(height: 12),
                ],
                // 2. Hero Banner Carousel
                HobbiesHeroBanner(
                  useReferenceArtwork: useReferenceArtwork,
                  flightPoints: effectiveFp,
                  onExploreTap: onExploreTap,
                  onMapTap: onMapTap,
                  onGalleryTap: onGalleryTap,
                ),
                const SizedBox(height: 12.0),

                // 3. Hobbies XP Card
                HobbiesXpCard(
                  currentXp: effectiveCurrentXp,
                  targetXp: effectiveTargetXp,
                  level: effectiveLevel,
                  onTap: onXpTap,
                ),
                const SizedBox(height: 14.0),

                // 4. Explore section heading & Quick Actions Grid
                _buildExploreSectionHeader(context),
                const SizedBox(height: 8.0),
                HobbiesQuickActionsGrid(
                  onConnectionsTap: onConnectionsTap,
                  onGalleryTap: onGalleryTap,
                  onDiaryTap: onDiaryTap,
                  onMapTap: onMapTap,
                ),
                const SizedBox(height: 16.0),

                // 5. Recommended People Section
                HobbiesRecommendedPeople(
                  state: effectiveRecState,
                  people: effectivePeople,
                  errorMessage: recommendationsErrorMessage,
                  onSeeAllTap: onSeeAllRecommendationsTap,
                  onPersonTap: onPersonTap,
                  onRetry: onRecommendationRetry,
                ),
                const SizedBox(height: 18.0),

                // 6. Dedicated Gallery Entry Card
                HobbiesGalleryEntryCard(onGalleryTap: onGalleryTap),
                const SizedBox(height: 16),
                if (onSafetyTap != null ||
                    onIntegrationsTap != null ||
                    onRecommendationPreferencesTap != null)
                  Card(
                    child: Column(
                      children: [
                        if (onSafetyTap != null)
                          ListTile(
                            leading: const Icon(Icons.shield_outlined),
                            title: const Text('Safety & privacy'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: onSafetyTap,
                          ),
                        if (onIntegrationsTap != null)
                          ListTile(
                            leading: const Icon(Icons.auto_awesome_outlined),
                            title: const Text('AI & Hobbies tools'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: onIntegrationsTap,
                          ),
                        if (onRecommendationPreferencesTap != null)
                          ListTile(
                            leading: const Icon(Icons.tune),
                            title: const Text('Recommendations preferences'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: onRecommendationPreferencesTap,
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24.0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExploreSectionHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8.0,
        runSpacing: 4.0,
        children: <Widget>[
          const Text(
            'Explore your Hobbies world',
            key: Key('hobbies_home_explore_heading'),
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark, // #0F2530
              letterSpacing: -0.3,
            ),
          ),
          if (onExploreTap != null)
            Semantics(
              button: true,
              label: 'See all explore hobbies',
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: 48.0,
                  minWidth: 48.0,
                ),
                child: InkWell(
                  key: const Key('hobbies_home_explore_see_all'),
                  onTap: onExploreTap,
                  borderRadius: BorderRadius.circular(12.0),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.0,
                      vertical: 8.0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'See all',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF064E3B), // 9.7:1 contrast
                          ),
                        ),
                        SizedBox(width: 2.0),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16.0,
                          color: Color(0xFF064E3B),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      key: const Key('hobbies_home_loading'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          HobbiesAppHeader(
            onSettingsTap: onSettingsTap,
            useDarkForeground: true,
            onNotificationTap: onNotificationTap,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: const Text(
                    'Loading Hobbies',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B392F),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(width: 34, height: 3, color: HobbiesColors.primary),
                for (final height in const <double>[140, 64, 64, 64]) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    height: height,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8EAE3),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Unable to load Hobbies home',
      child: Center(
        key: const Key('hobbies_home_error'),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.error_outline_rounded,
                size: 48.0,
                color: Color(0xFFE11D48),
              ),
              const SizedBox(height: 12.0),
              const Text(
                'Unable to Load Hobbies Home',
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6.0),
              Text(
                errorMessage ??
                    'A temporary issue occurred while loading your Hobbies dashboard. Please try again.',
                style: const TextStyle(
                  fontSize: 12.0,
                  color: Color(0xFF475569),
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...<Widget>[
                const SizedBox(height: 16.0),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48.0,
                    minWidth: 48.0,
                  ),
                  child: ElevatedButton(
                    key: const Key('hobbies_home_retry_btn'),
                    onPressed: onRetry,
                    child: const Text('Try Again'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAccessDeniedState(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Hobbies discovery and profile access restricted',
      child: const Center(
        key: Key('hobbies_home_access_denied'),
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.lock_outline_rounded,
                size: 48.0,
                color: Color(0xFF475569),
              ),
              SizedBox(height: 12.0),
              Text(
                'Hobbies Access Restricted',
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 6.0),
              Text(
                'Community discovery and Hobbies access are currently restricted for your account.',
                style: TextStyle(fontSize: 12.0, color: Color(0xFF475569)),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
