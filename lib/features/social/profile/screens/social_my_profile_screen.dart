import 'package:flutter/material.dart';
import 'social_profile_prototype.dart';
import '../viewmodels/social_profile_management_viewmodel.dart';

/// Presentation screen for viewing the caller's private Social profile (S20 My Social Profile).
///
/// Follows M5 Profile Management Governance:
/// - Displays authorized Social identity, photo, bio, and verification standing.
/// - Does not disclose other module identities or raw questionnaire answers.
/// - Includes entry to optional Personality Assessment quiz.
/// - Provides responsive layout supporting 320dp, 400dp, and 800dp viewports.
class SocialMyProfileScreen extends StatefulWidget {
  final SocialProfileManagementViewModel viewModel;
  final VoidCallback? onEditProfile;
  final VoidCallback? onTakePersonalityQuiz;
  final VoidCallback? onSettings;
  final VoidCallback? onDiscoveryPreferences;

  const SocialMyProfileScreen({
    super.key,
    required this.viewModel,
    this.onEditProfile,
    this.onTakePersonalityQuiz,
    this.onSettings,
    this.onDiscoveryPreferences,
  });

  @override
  State<SocialMyProfileScreen> createState() => _SocialMyProfileScreenState();
}

class _SocialMyProfileScreenState extends State<SocialMyProfileScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_onViewModelChanged);
    if (widget.viewModel.status == SocialProfileManagementStatus.initial) {
      widget.viewModel.loadProfile();
    }
  }

  @override
  void didUpdateWidget(covariant SocialMyProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.removeListener(_onViewModelChanged);
      widget.viewModel.addListener(_onViewModelChanged);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = SocialProfilePresentation.theme;
    final vm = widget.viewModel;

    return SocialDiscoveryScaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (widget.onSettings != null)
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: widget.onSettings,
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed:
                vm.isLoading ? null : () => vm.loadProfile(refresh: true),
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(context, vm, theme),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SocialProfileManagementViewModel vm,
    ThemeData theme,
  ) {
    if (vm.isAccessDenied) {
      return _buildAccessDeniedState(theme, vm);
    }

    if (vm.isError) {
      return _buildErrorState(theme, vm);
    }

    if (vm.isLoading && vm.profile.displayName.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final profile = vm.profile;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Column(
              children: [
                // Avatar & Name Card
                _buildProfileHeader(profile, theme),
                const SizedBox(height: 20),
                const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Your account controls',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700))),
                const SizedBox(height: 12),
                SocialProfileControlTile(
                    key: const Key('edit_profile_button'),
                    title: 'Edit Profile',
                    icon: Icons.edit_outlined,
                    onTap: widget.onEditProfile),
                const SizedBox(height: 10),
                if (widget.onDiscoveryPreferences != null && vm.isReady) ...[
                  _buildDiscoveryPreferencesEntry(),
                  const SizedBox(height: 10),
                ],
                _buildPersonalityEntryCard(theme),
                const SizedBox(height: 20),
                // Bio & Details Section
                _buildBioCard(profile, theme),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileHeader(dynamic profile, ThemeData theme) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: .05),
                    blurRadius: 12,
                    offset: const Offset(0, 4))
              ]),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const AspectRatio(
                aspectRatio: 16 / 10,
                child: ColoredBox(
                    color: Color(0xFFF9EDE5),
                    child: Center(
                        child: Icon(Icons.person,
                            size: 72,
                            color: SocialPrototypeColors.primaryPurple)))),
            Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text(
                                profile.displayName.isNotEmpty
                                    ? profile.displayName
                                    : 'Social Member',
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: SocialPrototypeColors.textPrimary,
                                    letterSpacing: -.3))),
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                                color: const Color(0xFFFFDECC),
                                borderRadius: BorderRadius.circular(999)),
                            child: const Text('Social',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        SocialPrototypeColors.primaryPurple)))
                      ]),
                      const SizedBox(height: 6),
                      const Text('Private Profile',
                          style: TextStyle(
                              fontSize: 14.5,
                              color: SocialPrototypeColors.textMuted)),
                    ])),
          ])),
      const SizedBox(height: 16),
      const SocialProfileSurface(
          radius: 20,
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Profile visibility',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            SizedBox(height: 3),
            Text('Manage your identity and permissions',
                style: TextStyle(
                    fontSize: 13, color: SocialPrototypeColors.textMuted))
          ])),
    ]);
  }

  Widget _buildPersonalityEntryCard(ThemeData theme) =>
      SocialProfileControlTile(
          title: 'Personality Quiz',
          icon: Icons.psychology_outlined,
          onTap: widget.onTakePersonalityQuiz);

  Widget _buildDiscoveryPreferencesEntry() => SocialProfileSurface(
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            key: const Key('social_discovery_preferences_entry'),
            onTap: widget.onDiscoveryPreferences,
            borderRadius: BorderRadius.circular(16),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  Icon(Icons.tune_outlined,
                      size: 36, color: SocialPrototypeColors.primaryPurple),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Discovery Preferences',
                            style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: SocialPrototypeColors.textPrimary)),
                        Text('Manage interests and matching preferences',
                            style: TextStyle(
                                fontSize: 13,
                                color: SocialPrototypeColors.textMuted)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Color(0xFF9E8E85)),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _buildBioCard(dynamic profile, ThemeData theme) {
    final bioText = profile.bio as String?;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About Me',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            (bioText != null && bioText.trim().isNotEmpty)
                ? bioText
                : 'No bio added yet. Tell other members about yourself!',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: (bioText != null && bioText.trim().isNotEmpty)
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessDeniedState(
      ThemeData theme, SocialProfileManagementViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Access Restricted', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              vm.errorMessage ??
                  'Adult eligibility verification and Social opt-in are required.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => vm.loadProfile(refresh: true),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(
      ThemeData theme, SocialProfileManagementViewModel vm) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Failed to Load Profile', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(vm.errorMessage ?? 'An unexpected error occurred.',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => vm.loadProfile(refresh: true),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
