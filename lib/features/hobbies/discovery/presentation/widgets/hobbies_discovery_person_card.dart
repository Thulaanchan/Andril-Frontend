import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_discovery_person.dart';

/// Two-column creator card for Hobbies People Discovery (CF-04).
///
/// Presents creator identity, primary hobby category tag, coarse location,
/// and connect trigger in a responsive card.
class HobbiesDiscoveryPersonCard extends StatefulWidget {
  /// Creator presentation data.
  final HobbiesDiscoveryPerson person;

  /// Callback when creator card is tapped.
  final VoidCallback? onTap;

  /// Callback when connect action is triggered.
  final VoidCallback? onConnect;

  /// Callback when bookmark toggle is tapped.
  final ValueChanged<bool>? onBookmarkChanged;

  /// Initial bookmarked state.
  final bool isBookmarked;

  /// Creates a [HobbiesDiscoveryPersonCard].
  const HobbiesDiscoveryPersonCard({
    super.key,
    required this.person,
    this.onTap,
    this.onConnect,
    this.onBookmarkChanged,
    this.isBookmarked = false,
  });

  @override
  State<HobbiesDiscoveryPersonCard> createState() =>
      _HobbiesDiscoveryPersonCardState();
}

class _HobbiesDiscoveryPersonCardState
    extends State<HobbiesDiscoveryPersonCard> {
  late bool _bookmarked;

  @override
  void initState() {
    super.initState();
    _bookmarked = widget.isBookmarked;
  }

  void _toggleBookmark() {
    setState(() {
      _bookmarked = !_bookmarked;
    });
    widget.onBookmarkChanged?.call(_bookmarked);
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    final canConnect = !person.isConnected &&
        !person.isPendingOutgoing &&
        widget.onConnect != null;

    return Semantics(
      label:
          'Creator profile for ${person.displayName}, ${person.primaryHobby}, ${person.city}',
      button: widget.onTap != null,
      enabled: widget.onTap != null,
      child: Material(
        color: HobbiesTheme.cardSurface,
        borderRadius: BorderRadius.circular(16.0),
        elevation: 0,
        child: InkWell(
          key: Key('hobbies_person_card_${person.id}'),
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(16.0),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.0),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x060F2530),
                  blurRadius: 6.0,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Row: Avatar & Bookmark
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Avatar with fallback
                    CircleAvatar(
                      radius: 24.0,
                      backgroundColor: const Color(0xFFCCFBF1),
                      backgroundImage: person.avatarAssetPath != null
                          ? AssetImage(person.avatarAssetPath!)
                          : null,
                      child: person.avatarAssetPath == null
                          ? Text(
                              person.displayName.isNotEmpty
                                  ? person.displayName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 18.0,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F766E),
                              ),
                            )
                          : null,
                    ),

                    // Bookmark icon button (min 48x48 touch target)
                    Semantics(
                      label:
                          _bookmarked ? 'Remove bookmark' : 'Bookmark creator',
                      button: widget.onBookmarkChanged != null,
                      enabled: widget.onBookmarkChanged != null,
                      child: IconButton(
                        key: Key('hobbies_person_bookmark_${person.id}'),
                        tooltip: widget.onBookmarkChanged == null
                            ? 'Bookmarks unavailable'
                            : (_bookmarked
                                ? 'Remove bookmark'
                                : 'Bookmark creator'),
                        constraints: const BoxConstraints(
                          minWidth: 48.0,
                          minHeight: 48.0,
                        ),
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          _bookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: _bookmarked
                              ? HobbiesColors.primary
                              : HobbiesTheme.textSecondary,
                          size: 22.0,
                        ),
                        onPressed: widget.onBookmarkChanged == null
                            ? null
                            : _toggleBookmark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8.0),

                // Creator Display Name & Verified Badge
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        person.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: HobbiesTheme.textDark,
                        ),
                      ),
                    ),
                    if (person.isVerified) ...[
                      const SizedBox(width: 4.0),
                      const Icon(
                        Icons.verified_rounded,
                        size: 15.0,
                        color: Color(0xFF0F766E),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2.0),

                // City / Location with pin
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 13.0,
                      color: HobbiesTheme.textSecondary,
                    ),
                    const SizedBox(width: 2.0),
                    Expanded(
                      child: Text(
                        person.city,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w400,
                          color: HobbiesTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8.0),

                // Category Tag Chips
                Wrap(
                  spacing: 4.0,
                  runSpacing: 4.0,
                  children: [
                    // Primary Hobby Chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 3.0,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6FAF4),
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Text(
                        person.primaryHobby,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF064E3B),
                        ),
                      ),
                    ),
                    if (person.interests.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 3.0,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: Text(
                          person.interests.first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w500,
                            color: HobbiesTheme.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12.0),

                // Connect Action Button (Min 48dp height)
                SizedBox(
                  width: double.infinity,
                  height: 48.0,
                  child: OutlinedButton(
                    key: Key('hobbies_person_connect_btn_${person.id}'),
                    onPressed: canConnect ? widget.onConnect : null,
                    style: OutlinedButton.styleFrom(
                      disabledBackgroundColor: const Color(0xFFF1F5F9),
                      disabledForegroundColor: HobbiesTheme.textSecondary,
                      backgroundColor: person.isConnected
                          ? const Color(0xFFF1F5F9)
                          : (person.isPendingOutgoing
                              ? const Color(0xFFFEF3C7)
                              : HobbiesColors.primary),
                      foregroundColor: person.isConnected
                          ? HobbiesTheme.textSecondary
                          : (person.isPendingOutgoing
                              ? const Color(0xFF92400E)
                              : Colors.white),
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(
                      person.isConnected
                          ? 'Connected'
                          : (person.isPendingOutgoing
                              ? 'Pending'
                              : (canConnect ? 'Connect' : 'Unavailable')),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: !canConnect
                            ? HobbiesTheme.textSecondary
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
