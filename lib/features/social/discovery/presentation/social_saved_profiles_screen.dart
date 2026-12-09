import 'package:flutter/material.dart';
import 'social_discovery_scaffold.dart';
import '../../../../app/themes/social/social_prototype_theme.dart';

import '../../../../app/themes/social/social_theme.dart';
import '../domain/social_candidate.dart';

/// Screen S15: Saved Profiles / Bookmarked Candidates (SOC-02).
///
/// Follows M5-FE-S15-UI-01 requirements:
/// - Renders grid/list of saved candidate cards with photo, name, age, and location.
/// - Provides open profile detail callback and remove bookmark callback.
/// - Houses loading, empty, access-denied, and error presentation states.
/// - Fails closed: Does not claim persistent server synchronization until backend bookmark contracts are activated.
/// - Clears private state upon session transitions.
/// - Responsive layout down to 320dp and under accessibility text scaling (1.3).
class SocialSavedProfilesScreen extends StatelessWidget {
  final List<SocialCandidate> savedProfiles;
  final bool isLoading;
  final bool isAccessDenied;
  final String? errorMessage;
  final VoidCallback? onBack;
  final ValueChanged<SocialCandidate>? onOpenProfile;
  final ValueChanged<SocialCandidate>? onRemoveProfile;
  final VoidCallback? onExploreMore;

  const SocialSavedProfilesScreen({
    super.key,
    this.savedProfiles = const [],
    this.isLoading = false,
    this.isAccessDenied = false,
    this.errorMessage,
    this.onBack,
    this.onOpenProfile,
    this.onRemoveProfile,
    this.onExploreMore,
  });

  @override
  Widget build(BuildContext context) {
    return SocialDiscoveryScaffold(
      title: 'Saved Profiles',
      subtitle: 'Profiles you privately bookmarked.',
      backgroundColor: AndrilSocialColors.cream,
      appBar: AppBar(
        backgroundColor: AndrilSocialColors.cream,
        foregroundColor: SocialPrototypeColors.textPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'Back',
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Saved Profiles',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: SocialPrototypeColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (isAccessDenied) {
      return _buildAccessDeniedView();
    }

    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AndrilSocialColors.royalPurple),
      );
    }

    if (errorMessage != null) {
      return _buildErrorView();
    }

    if (savedProfiles.isEmpty) {
      return _buildEmptyView();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          children: [
            // Notice: In-session bookmark notice
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SocialPrototypeColors.lavenderTint,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AndrilSocialColors.royalPurple.withValues(alpha: 0.2),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AndrilSocialColors.royalPurple,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bookmarks are retained during your active session.',
                      style: TextStyle(
                        fontSize: 12,
                        color: SocialPrototypeColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Profile Grid
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: savedProfiles.length + 1,
                itemBuilder: (context, index) {
                  if (index == savedProfiles.length)
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 24,
                      ),
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: onExploreMore,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SocialPrototypeColors.actionPurple,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text('Explore people'),
                        ),
                      ),
                    );
                  final candidate = savedProfiles[index];
                  return SocialPrototypeMemberRow(
                    name: '${candidate.displayName}, ${candidate.age}',
                    location: candidate.locationName ?? '',
                    photoUrl: candidate.primaryPhotoUrl,
                    verified: candidate.isVerified,
                    onTap: () => onOpenProfile?.call(candidate),
                    onRemove: () => onRemoveProfile?.call(candidate),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.bookmark_border_rounded,
              size: 64,
              color: AndrilSocialColors.copper,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Saved Profiles Yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'When you bookmark candidates while discovering people, they will be listed here for quick review.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            if (onExploreMore != null)
              ElevatedButton(
                onPressed: onExploreMore,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AndrilSocialColors.royalPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  minimumSize: const Size(140, 48),
                ),
                child: const Text('Explore People'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessDeniedView() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 64,
              color: AndrilSocialColors.royalPurple,
            ),
            SizedBox(height: 16),
            Text(
              'Access Restricted',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Signed-in module authorization is required to view saved profiles.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: Colors.redAccent,
            ),
            const SizedBox(height: 16),
            const Text(
              'Unable to Load Profiles',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ?? 'An error occurred.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: SocialPrototypeColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
