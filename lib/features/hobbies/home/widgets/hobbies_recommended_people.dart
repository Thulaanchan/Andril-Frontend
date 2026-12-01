import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_theme.dart';

/// Presentation state for the Hobbies Recommended People section.
enum HobbiesRecommendedState {
  /// Default/uninitialized state where recommendations are unavailable.
  unavailable,

  /// Asynchronously loading recommendations (renders non-identifiable skeleton).
  loading,

  /// Successfully loaded recommendations, but the list is empty.
  empty,

  /// Successfully loaded recommendations with at least one eligible profile.
  ready,

  /// Error loading recommendations (network or transient failure).
  error,

  /// User does not have permission or has not opted into Hobbies discovery.
  accessDenied,
}

/// Lightweight, Hobbies-scoped presentation model for a recommended person.
///
/// Contains strictly authorized presentation data passed into the view.
/// Zero location disclosures, client-side matching, scoring, romantic compatibility, or private media fields.
class HobbiesRecommendedPerson {
  /// Opaque unique profile identifier (used solely for callback handling).
  final String id;

  /// Hobbies-scoped public display name.
  final String displayName;

  /// Primary hobby interest tag (e.g. 'Photography', 'Hiking', 'Chess').
  final String primaryHobby;

  /// Creates a [HobbiesRecommendedPerson].
  const HobbiesRecommendedPerson({
    required this.id,
    required this.displayName,
    required this.primaryHobby,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesRecommendedPerson &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          displayName == other.displayName &&
          primaryHobby == other.primaryHobby;

  @override
  int get hashCode =>
      id.hashCode ^ displayName.hashCode ^ primaryHobby.hashCode;
}

/// Reusable presentation component displaying the 'Recommended hobby people' section.
///
/// Adheres strictly to ANDRIL production specifications:
/// - Distinct states: [unavailable], [loading], [empty], [ready], [error], [accessDenied].
/// - Section header with 'Recommended hobby people' and optional 'See all >' action.
/// - Horizontal list of person cards with generic local avatar and high-contrast typography.
/// - Minimum 48dp touch targets on all interactive items.
/// - Zero identifiable profile data shown in loading, empty, error, or accessDenied states.
/// - Content-driven sizing: scales naturally without fixed-height truncation or overflow.
class HobbiesRecommendedPeople extends StatelessWidget {
  /// Current presentation state of the section.
  final HobbiesRecommendedState state;

  /// List of eligible recommended people (displayed only when [state] is [HobbiesRecommendedState.ready]).
  final List<HobbiesRecommendedPerson>? people;

  /// Optional message displayed in [HobbiesRecommendedState.error] state.
  final String? errorMessage;

  /// Callback invoked when the user taps 'See all >'.
  final VoidCallback? onSeeAllTap;

  /// Callback invoked when the user selects a person card, passing their opaque [id].
  final ValueChanged<String>? onPersonTap;

  /// Callback invoked when the user taps the retry button in [HobbiesRecommendedState.error].
  final VoidCallback? onRetry;

  /// Creates a [HobbiesRecommendedPeople] section.
  const HobbiesRecommendedPeople({
    super.key,
    this.state = HobbiesRecommendedState.unavailable,
    this.people,
    this.errorMessage,
    this.onSeeAllTap,
    this.onPersonTap,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Section Header
        _buildSectionHeader(context),
        const SizedBox(height: 10.0),

        // Section Body by State
        _buildBody(context),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Section Header: "Recommended hobby people" + Optional "See all >"
  // ---------------------------------------------------------------------------
  Widget _buildSectionHeader(BuildContext context) {
    final bool isSeeAllActive = onSeeAllTap != null &&
        (state == HobbiesRecommendedState.ready ||
            state == HobbiesRecommendedState.empty);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        const Expanded(
          child: Text(
            'Recommended hobby people',
            key: Key('hobbies_recommended_people_heading'),
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark, // #0F2530 (14.5:1 contrast)
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (onSeeAllTap != null)
          Semantics(
            button: true,
            enabled: isSeeAllActive,
            label: isSeeAllActive
                ? 'See all recommended hobby people'
                : 'See all recommended hobby people (Unavailable)',
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 48.0,
                minWidth: 48.0,
              ),
              child: InkWell(
                key: const Key('hobbies_recommended_people_see_all'),
                onTap: isSeeAllActive ? onSeeAllTap : null,
                borderRadius: BorderRadius.circular(12.0),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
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
                          color: isSeeAllActive
                              ? const Color(0xFF064E3B) // 9.7:1 contrast
                              : const Color(0xFF475569), // 7.5:1 contrast
                        ),
                      ),
                      const SizedBox(width: 2.0),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16.0,
                        color: isSeeAllActive
                            ? const Color(0xFF064E3B)
                            : const Color(0xFF475569),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Section Body Switch
  // ---------------------------------------------------------------------------
  Widget _buildBody(BuildContext context) {
    switch (state) {
      case HobbiesRecommendedState.ready:
        final List<HobbiesRecommendedPerson> list =
            people ?? const <HobbiesRecommendedPerson>[];
        if (list.isEmpty) {
          return _buildEmptyState(context);
        }
        return _buildReadyList(context, list);

      case HobbiesRecommendedState.loading:
        return _buildLoadingState(context);

      case HobbiesRecommendedState.empty:
        return _buildEmptyState(context);

      case HobbiesRecommendedState.error:
        return _buildErrorState(context);

      case HobbiesRecommendedState.accessDenied:
        return _buildAccessDeniedState(context);

      case HobbiesRecommendedState.unavailable:
        return _buildUnavailableState(context);
    }
  }

  // ---------------------------------------------------------------------------
  // Ready State: Naturally Sized Horizontal Scrollable Row of Person Cards
  // ---------------------------------------------------------------------------
  Widget _buildReadyList(
    BuildContext context,
    List<HobbiesRecommendedPerson> list,
  ) {
    return SingleChildScrollView(
      key: const Key('hobbies_recommended_people_scroll_view'),
      scrollDirection: Axis.horizontal,
      physics: const ClampingScrollPhysics(),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List<Widget>.generate(list.length, (int index) {
            final HobbiesRecommendedPerson person = list[index];
            return Padding(
              padding: EdgeInsets.only(
                right: index == list.length - 1 ? 0.0 : 12.0,
              ),
              child: _buildPersonCard(context, person),
            );
          }),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Reusable Individual Person Card
  // ---------------------------------------------------------------------------
  Widget _buildPersonCard(
    BuildContext context,
    HobbiesRecommendedPerson person,
  ) {
    final bool isInteractive = onPersonTap != null;

    return Semantics(
      container: true,
      button: isInteractive,
      enabled: isInteractive,
      label:
          'Recommended creator: ${person.displayName}, Hobby: ${person.primaryHobby}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('hobbies_recommended_person_card_${person.id}'),
          onTap: isInteractive ? () => onPersonTap!(person.id) : null,
          borderRadius: BorderRadius.circular(18.0),
          child: Container(
            width: 140.0,
            padding: const EdgeInsets.fromLTRB(10.0, 12.0, 10.0, 12.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(color: const Color(0xFFD1FAE5), width: 1.0),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF064E3B).withValues(alpha: 0.04),
                  blurRadius: 8.0,
                  offset: const Offset(0.0, 2.0),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Generic Local Avatar Placeholder
                ExcludeSemantics(
                  child: Container(
                    width: 52.0,
                    height: 52.0,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFDCFCE7),
                      border: Border.all(
                        color: const Color(0xFFA7F3D0),
                        width: 1.5,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.person_rounded,
                        size: 28.0,
                        color: Color(0xFF064E3B), // 9.7:1 contrast
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8.0),

                // Name & Hobby details
                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Display Name (allows wrapping to 2 lines for complete readability)
                    Text(
                      person.displayName,
                      style: const TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w800,
                        color: HobbiesTheme.textDark, // #0F2530
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6.0),

                    // Primary Hobby Badge (Wrappable row)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7.0,
                        vertical: 3.0,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(8.0),
                        border: Border.all(
                          color: const Color(0xFFD1FAE5),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            _hobbyIconFor(person.primaryHobby),
                            size: 11.0,
                            color: const Color(0xFF064E3B),
                          ),
                          const SizedBox(width: 3.0),
                          Flexible(
                            child: Text(
                              person.primaryHobby,
                              style: const TextStyle(
                                fontSize: 10.0,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF064E3B), // 9.7:1 contrast
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Loading State: Non-identifiable Skeleton Placeholders
  // ---------------------------------------------------------------------------
  Widget _buildLoadingState(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Loading recommended hobby people',
      child: SizedBox(
        height: 180.0,
        child: ListView.separated(
          key: const Key('hobbies_recommended_people_loading'),
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          separatorBuilder: (BuildContext context, int index) =>
              const SizedBox(width: 12.0),
          itemBuilder: (BuildContext context, int index) {
            return Container(
              width: 136.0,
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18.0),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: <Widget>[
                  // Generic Skeleton Circle
                  Container(
                    width: 48.0,
                    height: 48.0,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF1F5F9),
                      shape: BoxShape.circle,
                    ),
                  ),
                  // Skeleton Name Bar
                  Container(
                    width: 80.0,
                    height: 12.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4.0),
                    ),
                  ),
                  // Skeleton Hobby Tag Bar
                  Container(
                    width: 60.0,
                    height: 10.0,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(4.0),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Empty State: "No New Recommendations"
  // ---------------------------------------------------------------------------
  Widget _buildEmptyState(BuildContext context) {
    return Container(
      key: const Key('hobbies_recommended_people_empty'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(color: const Color(0xFFD1FAE5)),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.people_outline_rounded,
            size: 26.0,
            color: Color(0xFF064E3B),
          ),
          SizedBox(height: 8.0),
          Text(
            'No New Recommendations',
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
          ),
          SizedBox(height: 4.0),
          Text(
            'No additional hobby creators are currently available.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569), // 7.5:1 contrast
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Unavailable State: "Recommendations Unavailable"
  // ---------------------------------------------------------------------------
  Widget _buildUnavailableState(BuildContext context) {
    return Container(
      key: const Key('hobbies_recommended_people_unavailable'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.interests_outlined,
            size: 28.0,
            color: Color(0xFF475569),
          ),
          SizedBox(height: 8.0),
          Text(
            'Recommendations Unavailable',
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
          ),
          SizedBox(height: 4.0),
          Text(
            'Hobbies creator suggestions are currently unavailable.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Error State: "Unable to Load Recommendations" + Optional Retry
  // ---------------------------------------------------------------------------
  Widget _buildErrorState(BuildContext context) {
    return Container(
      key: const Key('hobbies_recommended_people_error'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(color: const Color(0xFFFECDD3)), // Rose 200 border
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            size: 28.0,
            color: Color(0xFFE11D48), // Rose 600
          ),
          const SizedBox(height: 8.0),
          const Text(
            'Unable to Load Recommendations',
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 4.0),
          const Text(
            'A temporary issue occurred while loading recommendations. Please try again.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569),
            ),
          ),
          if (onRetry != null) ...<Widget>[
            const SizedBox(height: 12.0),
            ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: 48.0, minWidth: 48.0),
              child: OutlinedButton(
                key: const Key('hobbies_recommended_people_retry_btn'),
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF064E3B),
                  side: const BorderSide(color: Color(0xFFA7F3D0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20.0),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                ),
                child: const Text(
                  'Try Again',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Access Denied State: Privacy / Discovery Opt-in Required
  // ---------------------------------------------------------------------------
  Widget _buildAccessDeniedState(BuildContext context) {
    return Container(
      key: const Key('hobbies_recommended_people_access_denied'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.lock_outline_rounded,
            size: 28.0,
            color: Color(0xFF475569),
          ),
          SizedBox(height: 8.0),
          Text(
            'Discovery Access Restricted',
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
          ),
          SizedBox(height: 4.0),
          Text(
            'Community discovery is currently unavailable for your profile.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  // Helper: Vector Icon Resolver for Primary Hobby
  static IconData _hobbyIconFor(String hobby) {
    final String lower = hobby.toLowerCase();
    if (lower.contains('photo') || lower.contains('camera')) {
      return Icons.camera_alt_outlined;
    }
    if (lower.contains('hik') || lower.contains('trail')) {
      return Icons.terrain_outlined;
    }
    if (lower.contains('chess') || lower.contains('puzzle')) {
      return Icons.extension_outlined;
    }
    if (lower.contains('art') ||
        lower.contains('paint') ||
        lower.contains('draw')) {
      return Icons.palette_outlined;
    }
    if (lower.contains('garden') || lower.contains('plant')) {
      return Icons.eco_outlined;
    }
    if (lower.contains('music') || lower.contains('guitar')) {
      return Icons.music_note_outlined;
    }
    return Icons.interests_outlined;
  }
}
