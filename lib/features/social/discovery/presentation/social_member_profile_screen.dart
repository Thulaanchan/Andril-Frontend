import 'package:flutter/material.dart';
import 'social_discovery_scaffold.dart';
import '../../../../app/themes/social/social_prototype_theme.dart';

import '../../../../app/themes/social/social_theme.dart';
import '../domain/social_candidate.dart';

/// Screen S10: Member Profile Expanded Inspection (SOC-02).
///
/// Follows M5-FE-S10-UI-01 requirements:
/// - Renders rich profile photo presentation with carousel / fallback.
/// - Presents verified badge, display name, age, coarse location, and distance pill.
/// - Presents "About Me" biography, "Interests" chips, and "Looking For" connection goals.
/// - Provides Report and Block entry points via top overflow menu without duplicating M6 functionality.
/// - Provides bottom action bar with Pass, Bookmark / Save, and Like callbacks.
/// - Fails closed: Prevents other-module identity disclosure, raw personality responses, or precise GPS coordinates.
/// - Responsive layout down to 320dp and under accessibility text scaling (1.3).
class SocialMemberProfileScreen extends StatefulWidget {
  final SocialCandidate candidate;
  final VoidCallback? onBack;
  final VoidCallback? onPass;
  final VoidCallback? onLike;
  final VoidCallback? onBookmark;
  final bool isBookmarked;
  final VoidCallback? onReport;
  final VoidCallback? onBlock;
  final ValueChanged<int>? onPhotoTap;
  final VoidCallback? onOpenGallery;

  const SocialMemberProfileScreen({
    super.key,
    required this.candidate,
    this.onBack,
    this.onPass,
    this.onLike,
    this.onBookmark,
    this.isBookmarked = false,
    this.onReport,
    this.onBlock,
    this.onPhotoTap,
    this.onOpenGallery,
  });

  @override
  State<SocialMemberProfileScreen> createState() =>
      _SocialMemberProfileScreenState();
}

class _SocialMemberProfileScreenState extends State<SocialMemberProfileScreen> {
  int _activePhotoIndex = 0;

  SocialCandidate get _candidate => widget.candidate;

  @override
  Widget build(BuildContext context) {
    final photos = _candidate.photoUrls;
    return SocialDiscoveryScaffold(
        appBar: AppBar(
            leading: IconButton(
                tooltip: 'Back',
                onPressed:
                    widget.onBack ?? () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded))),
        body: Column(children: [
          Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                    color: SocialPrototypeColors.borderLight),
                                boxShadow: [
                                  BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: .05),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4))
                                ]),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AspectRatio(
                                      aspectRatio: 1.45,
                                      child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            if (photos.isNotEmpty)
                                              PageView.builder(
                                                  itemCount: photos.length,
                                                  onPageChanged: (index) =>
                                                      setState(() =>
                                                          _activePhotoIndex =
                                                              index),
                                                  itemBuilder: (context, index) => GestureDetector(
                                                      onTap: () =>
                                                          widget.onPhotoTap != null
                                                              ? widget.onPhotoTap!(
                                                                  index)
                                                              : widget
                                                                  .onOpenGallery
                                                                  ?.call(),
                                                      child: Image.network(
                                                          photos[index],
                                                          fit: BoxFit.cover,
                                                          errorBuilder: (_, __, ___) =>
                                                              _buildAvatarFallback())))
                                            else
                                              _buildAvatarFallback(),
                                            Positioned(
                                                top: 8,
                                                right: 8,
                                                child: PopupMenuButton<String>(
                                                    tooltip: 'Options',
                                                    onSelected: (value) {
                                                      if (value == 'report')
                                                        widget.onReport?.call();
                                                      if (value == 'block')
                                                        widget.onBlock?.call();
                                                    },
                                                    itemBuilder: (_) => [
                                                          PopupMenuItem(
                                                              value: 'report',
                                                              enabled: widget
                                                                      .onReport !=
                                                                  null,
                                                              child: const Text(
                                                                  'Report Profile')),
                                                          PopupMenuItem(
                                                              value: 'block',
                                                              enabled: widget
                                                                      .onBlock !=
                                                                  null,
                                                              child: const Text(
                                                                  'Block Member'))
                                                        ],
                                                    icon: const Icon(
                                                        Icons.more_vert_rounded,
                                                        color: Colors.white))),
                                            if (photos.length > 1)
                                              Positioned(
                                                  bottom: 12,
                                                  right: 12,
                                                  child: InkWell(
                                                      onTap:
                                                          widget.onOpenGallery,
                                                      child: Container(
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(12),
                                                          decoration: BoxDecoration(
                                                              color: Colors
                                                                  .black54,
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                      12)),
                                                          child: Text(
                                                              '${photos.length}',
                                                              style: const TextStyle(
                                                                  color: Colors
                                                                      .white))))),
                                            if (photos.length > 1)
                                              Positioned(
                                                  bottom: 8,
                                                  left: 12,
                                                  child: Text(
                                                      '${_activePhotoIndex + 1} / ${photos.length}',
                                                      style: const TextStyle(
                                                          color:
                                                              Colors.white))),
                                          ])),
                                  Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                      child: Text(
                                                          '${_candidate.displayName}, ${_candidate.age}',
                                                          style: const TextStyle(
                                                              fontSize: 22,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color: SocialPrototypeColors
                                                                  .textPrimary,
                                                              letterSpacing:
                                                                  -.3))),
                                                  if (_candidate.isVerified)
                                                    const Icon(Icons.verified,
                                                        color:
                                                            AndrilSocialColors
                                                                .royalPurple,
                                                        size: 20),
                                                  Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 12,
                                                          vertical: 5),
                                                      decoration: BoxDecoration(
                                                          color: const Color(
                                                              0xFFFDEEE3),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                                      999)),
                                                      child: const Text(
                                                          'Social',
                                                          style: TextStyle(
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              color: SocialPrototypeColors
                                                                  .copperAccent)))
                                                ]),
                                            const SizedBox(height: 2),
                                            Wrap(spacing: 8, children: [
                                              if (_candidate.locationName !=
                                                  null)
                                                Text(_candidate.locationName!,
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        color:
                                                            SocialPrototypeColors
                                                                .textMuted)),
                                              if (_candidate
                                                      .approximateDistanceKm !=
                                                  null)
                                                Text(
                                                    '${_candidate.approximateDistanceKm} km away',
                                                    style: const TextStyle(
                                                        fontSize: 13,
                                                        color:
                                                            SocialPrototypeColors
                                                                .textMuted))
                                            ]),
                                            const SizedBox(height: 14),
                                            const Divider(
                                                height: 1,
                                                color: SocialPrototypeColors
                                                    .borderLight),
                                            if (_candidate.biography !=
                                                null) ...[
                                              const SizedBox(height: 16),
                                              const Text('About Me',
                                                  style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          SocialPrototypeColors
                                                              .textPrimary)),
                                              const SizedBox(height: 6),
                                              Text(_candidate.biography!,
                                                  style: const TextStyle(
                                                      fontSize: 14,
                                                      height: 1.45,
                                                      color:
                                                          SocialPrototypeColors
                                                              .textSecondary))
                                            ],
                                          ])),
                                ])),
                        const SizedBox(height: 20),
                        const Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text('What we can share',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color:
                                          SocialPrototypeColors.textPrimary)),
                              Text('Privacy-safe',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          SocialPrototypeColors.copperAccent))
                            ]),
                        const SizedBox(height: 12),
                        Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: SocialPrototypeColors.borderLight)),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (_candidate
                                      .sharedConnectionGoals.isNotEmpty) ...[
                                    const Text('Looking For',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: SocialPrototypeColors
                                                .textMuted)),
                                    const SizedBox(height: 6),
                                    Wrap(spacing: 8, children: [
                                      for (final goal
                                          in _candidate.sharedConnectionGoals)
                                        Text(goal,
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: SocialPrototypeColors
                                                    .textPrimary))
                                    ]),
                                    const SizedBox(height: 16)
                                  ],
                                  if (_candidate
                                      .sharedLanguages.isNotEmpty) ...[
                                    const Text('Languages',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: SocialPrototypeColors
                                                .textMuted)),
                                    const SizedBox(height: 6),
                                    Wrap(spacing: 8, children: [
                                      for (final language
                                          in _candidate.sharedLanguages)
                                        Text(language,
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: SocialPrototypeColors
                                                    .textPrimary))
                                    ])
                                  ],
                                  if (_candidate.interests.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    const Text('Interests'),
                                    Wrap(spacing: 8, children: [
                                      for (final interest
                                          in _candidate.interests)
                                        Chip(label: Text(interest))
                                    ])
                                  ],
                                ])),
                      ]))),
          SafeArea(
              top: false,
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Row(children: [
                    IconButton(
                        tooltip: 'Pass',
                        onPressed: widget.onPass,
                        icon: const Icon(Icons.close_rounded,
                            color: SocialPrototypeColors.copperAccent)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: ElevatedButton(
                            onPressed: widget.onLike,
                            child: const FittedBox(
                                fit: BoxFit.scaleDown, child: Text('Connect')),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: AndrilSocialColors.royalPurple,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 52),
                                shape: const StadiumBorder()))),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                        onPressed: widget.onBookmark,
                        icon: Icon(widget.isBookmarked
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded),
                        label: Text(widget.isBookmarked ? 'Saved' : 'Save'),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            shape: const StadiumBorder()))
                  ]))),
        ]));
  }

  Widget _buildAvatarFallback() {
    return Container(
      color: SocialPrototypeColors.lavenderTint,
      child: Center(
        child: Text(
          _candidate.displayName.isNotEmpty
              ? _candidate.displayName[0].toUpperCase()
              : '?',
          style: const TextStyle(
            fontSize: 80,
            fontWeight: FontWeight.bold,
            color: AndrilSocialColors.royalPurple,
          ),
        ),
      ),
    );
  }
}
