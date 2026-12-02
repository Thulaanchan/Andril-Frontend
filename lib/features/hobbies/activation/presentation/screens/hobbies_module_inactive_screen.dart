import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';

/// Dormant / Inactive Hobbies module screen (`H80`).
class HobbiesModuleInactiveScreen extends StatelessWidget {
  const HobbiesModuleInactiveScreen({
    super.key,
    this.canReactivate = false,
    this.onReactivateTap,
    this.onBackToHubTap,
  });

  final bool canReactivate;
  final VoidCallback? onReactivateTap;
  final VoidCallback? onBackToHubTap;

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Hobbies Module Dormant',
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const CircleAvatar(
                    radius: 34,
                    backgroundColor: Color(0xFFFEF3C7),
                    child: Icon(
                      Icons.bedtime_outlined,
                      size: 34,
                      color: Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Hobbies Profile Inactive',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: HobbiesTheme.textDark,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your Hobbies module profile is currently deactivated. Other ANDRIL modules remain independent. Reactivate your Hobbies identity when module activation services are available.',
                    style: TextStyle(
                      fontSize: 13,
                      color: HobbiesTheme.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('hobbies_inactive_reactivate_button'),
                      onPressed: canReactivate ? onReactivateTap : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: HobbiesColors.primary,
                      ),
                      child: Text(
                        canReactivate
                            ? 'Reactivate Hobbies Profile'
                            : 'Reactivation Unavailable',
                      ),
                    ),
                  ),
                  if (onBackToHubTap != null) ...<Widget>[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onBackToHubTap,
                      child: const Text('Return to Main App Hub'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
