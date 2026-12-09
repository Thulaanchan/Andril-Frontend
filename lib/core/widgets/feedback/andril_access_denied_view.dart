import 'package:flutter/material.dart';

/// A presentation boundary. The caller must supply a verified authorization
/// result; this widget never decides whether a member may enter a module.
enum AndrilAccessState {
  denied,
  setupRequired,
  ageRestricted,
  consentRequired,
  unavailable,
  loading,
}

class AndrilAccessDeniedView extends StatelessWidget {
  const AndrilAccessDeniedView({
    super.key,
    required this.moduleName,
    required this.state,
    required this.accentColor,
    this.onReturn,
    this.onSwitchModule,
    this.onRetry,
    this.explanation,
    this.eyebrow,
  });

  final String moduleName;
  final AndrilAccessState state;
  final Color accentColor;
  final VoidCallback? onReturn;
  final VoidCallback? onSwitchModule;
  final VoidCallback? onRetry;
  final String? explanation;
  final String? eyebrow;

  @override
  Widget build(BuildContext context) {
    final (title, message, icon) = switch (state) {
      AndrilAccessState.denied => (
          '$moduleName access restricted',
          'This account is not currently authorized for $moduleName. You can return or switch to another available module.',
          Icons.lock_outline_rounded,
        ),
      AndrilAccessState.setupRequired => (
          '$moduleName setup required',
          'Complete the required $moduleName setup before opening this area.',
          Icons.person_outline_rounded,
        ),
      AndrilAccessState.ageRestricted => (
          '$moduleName age restriction',
          'This area is available only to members who meet its age requirement.',
          Icons.shield_outlined,
        ),
      AndrilAccessState.consentRequired => (
          '$moduleName consent required',
          'Enable the required module consent in your account settings to continue.',
          Icons.verified_user_outlined,
        ),
      AndrilAccessState.unavailable => (
          '$moduleName temporarily unavailable',
          'We could not verify access right now. Your private information remains hidden.',
          Icons.cloud_off_outlined,
        ),
      AndrilAccessState.loading => (
          'Checking $moduleName access',
          'Please wait while access is verified.',
          Icons.hourglass_empty_rounded,
        ),
    };

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eyebrow != null) ...[
                  Text(eyebrow!,
                      style: TextStyle(
                          color: accentColor, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                ],
                Image.asset(
                  'assets/branding/andril_black_logo.png',
                  height: 36,
                  semanticLabel: 'ANDRIL',
                  errorBuilder: (_, __, ___) => const Text('ANDRIL'),
                ),
                const SizedBox(height: 24),
                state == AndrilAccessState.loading
                    ? CircularProgressIndicator(color: accentColor)
                    : Icon(icon, color: accentColor, size: 56),
                const SizedBox(height: 20),
                if (state == AndrilAccessState.denied) ...[
                  Text('Access Restricted',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                ],
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: (state == AndrilAccessState.denied
                          ? Theme.of(context).textTheme.titleMedium
                          : Theme.of(context).textTheme.headlineSmall)
                      ?.copyWith(
                          color: accentColor, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  explanation ?? message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 24),
                if (onReturn != null && state != AndrilAccessState.loading)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: accentColor,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: onReturn,
                      child: const Text('Return'),
                    ),
                  ),
                if (onSwitchModule != null &&
                    state != AndrilAccessState.loading)
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: accentColor,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: onSwitchModule,
                    child: const Text('Switch Module'),
                  ),
                if (state == AndrilAccessState.unavailable && onRetry != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: accentColor,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
