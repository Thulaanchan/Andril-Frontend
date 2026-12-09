import 'package:flutter/material.dart';

import '../../../../app/themes/learning/learning_colors.dart';
import '../domain/entities/learning_profile.dart';

/// LRN-S10 owner view. Values come only from the authorized Learning profile.
class LearningProfileOwnerScreen extends StatelessWidget {
  const LearningProfileOwnerScreen({
    super.key,
    required this.profile,
    required this.onEditProfile,
  });

  final LearningProfile profile;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final name = profile.displayName.trim();
    final bio = profile.bio?.trim();
    final avatar = profile.avatarUrl?.trim();
    return ColoredBox(
      color: LearningColors.background,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
          children: [
            const Text('Learning Profile',
                style: TextStyle(
                    color: LearningColors.primary,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              'My Learning Profile',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: LearningColors.heading,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Manage your learning identity and showcase your goals.',
            ),
            const SizedBox(height: 20),
            _section(
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor: LearningColors.primary.withValues(
                          alpha: .12,
                        ),
                        foregroundImage: avatar == null || avatar.isEmpty
                            ? null
                            : NetworkImage(avatar),
                        child: avatar == null || avatar.isEmpty
                            ? const Icon(Icons.person, size: 36)
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? 'Learning member' : name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              key: const Key('learning_profile_edit_button'),
                              style: FilledButton.styleFrom(
                                backgroundColor: LearningColors.primary,
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: onEditProfile,
                              icon: const Icon(Icons.edit_outlined),
                              label: const Text('Edit Profile'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 20,
                        color: LearningColors.primary,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Your learning identity is private to the Learning module.',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _heading(context, Icons.description_outlined, 'About Me'),
                  const SizedBox(height: 10),
                  Text(
                    bio == null || bio.isEmpty
                        ? 'Add an introduction in Edit Profile.'
                        : bio,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _heading(context, Icons.photo_library_outlined, 'My Photos'),
                  const SizedBox(height: 10),
                  const Text(
                    'Learning photos are unavailable until the gallery service is connected.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _heading(
                    context,
                    Icons.track_changes_outlined,
                    'Skills & Learning Goals',
                  ),
                  const SizedBox(height: 12),
                  if (profile.skillsToLearn.isEmpty &&
                      profile.skillsToShare.isEmpty &&
                      profile.learningGoals.isEmpty)
                    const Text('Add skills and goals in Edit Profile.'),
                  if (profile.skillsToLearn.isNotEmpty) ...[
                    const Text(
                      'Learning',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: profile.skillsToLearn
                          .map((skill) => Chip(label: Text(skill)))
                          .toList(),
                    ),
                  ],
                  if (profile.skillsToShare.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Sharing',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: profile.skillsToShare
                          .map((skill) => Chip(label: Text(skill)))
                          .toList(),
                    ),
                  ],
                  if (profile.learningGoals.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final goal in profile.learningGoals)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.flag_outlined,
                              size: 20,
                              color: LearningColors.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(goal)),
                          ],
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      key: const Key('learning_profile_manage_goals_button'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: onEditProfile,
                      child: const Text('Manage Skills & Goals'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({required Widget child}) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: LearningColors.primary.withValues(alpha: .15)),
        ),
        child: child,
      );

  Widget _heading(BuildContext context, IconData icon, String title) => Row(
        children: [
          Icon(icon, color: LearningColors.primary),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: LearningColors.heading,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
        ],
      );
}
