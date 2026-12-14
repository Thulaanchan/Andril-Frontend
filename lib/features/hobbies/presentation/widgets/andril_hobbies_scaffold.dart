import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../../app/themes/hobbies/hobbies_typography.dart';
import '../../../../app/themes/hobbies/painters/teal_wave_painter.dart';

/// Reusable base scaffold component for the ANDRIL Hobbies module.
///
/// Unifies the approved Material 3 Hobbies theme, soft mint canvas background,
/// and optional organic decorative wave header while supporting caller-provided
/// content, titles, and actions across future Hobbies screens (Home, Gallery,
/// Clubs, Map, Profile).
///
/// Architecture & Accessibility Notes:
/// - Enforces [HobbiesTheme.lightTheme] so all child widgets consume the approved
///   Hobbies Material 3 colorScheme, textTheme, and accessible button themes.
/// - The decorative wave is wrapped in [IgnorePointer] and [ExcludeSemantics] so it
///   never intercepts touches or interferes with screen readers.
/// - Supports contextual back within Hobbies; it does not create cross-module
///   navigation shortcuts or grant route access.
class AndrilHobbiesScaffold extends StatelessWidget {
  /// The primary content widget to display within the scaffold.
  final Widget body;

  /// Optional screen title displayed in the AppBar.
  final String? title;

  /// Whether to render the decorative teal wave header behind the screen content.
  final bool showWave;

  /// Optional action widgets displayed on the trailing side of the AppBar.
  final List<Widget>? actions;

  /// Nominal wave header height when [showWave] is true.
  final double waveHeight;

  /// Optional bottom navigation bar displayed at the bottom of the scaffold.
  final Widget? bottomNavigationBar;
  final bool showBackButton;
  final VoidCallback? onBack;
  final Key? backButtonKey;
  final Key? headerKey;

  /// Creates an [AndrilHobbiesScaffold].
  const AndrilHobbiesScaffold({
    super.key,
    required this.body,
    this.title,
    this.showWave = true,
    this.actions,
    this.waveHeight = TealWavePainter.defaultWaveHeight,
    this.bottomNavigationBar,
    this.showBackButton = true,
    this.onBack,
    this.backButtonKey,
    this.headerKey,
  });

  Widget? _backButton(BuildContext context) {
    if (!showBackButton) return null;
    final navigator = Navigator.of(context);
    final router = GoRouter.maybeOf(context);
    final path = router?.routeInformationProvider.value.uri.path;
    final isRoot =
        path == null ||
        const {
          '/hobbies/home',
          '/hobbies/welcome',
          '/hobbies/inactive',
          '/hobbies/access-denied',
        }.contains(path);
    if (onBack == null && !navigator.canPop() && isRoot) return null;
    return BackButton(
      key: backButtonKey,
      onPressed:
          onBack ??
          () {
            if (navigator.canPop()) {
              navigator.maybePop();
            } else if (router != null) {
              var parent = '/hobbies/home';
              if (path == '/hobbies/flight-points/history')
                parent = '/hobbies/flight-points';
              if (path == '/hobbies/xp/history') parent = '/hobbies/xp';
              if (path != null &&
                  RegExp(
                    r'^/hobbies/clubs/[^/]+/(manage|reports|discussions)$',
                  ).hasMatch(path)) {
                parent = path.substring(0, path.lastIndexOf('/'));
              }
              if (path != null && path.startsWith('/hobbies/map/places/'))
                parent = '/hobbies/map';
              router.go(parent);
            }
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HobbiesTheme.lightTheme,
      child: Builder(
        builder: (BuildContext themedContext) {
          final ThemeData theme = Theme.of(themedContext);
          final bool hasAppBar = title != null || actions != null;

          return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            extendBodyBehindAppBar: false,
            bottomNavigationBar: bottomNavigationBar,
            appBar: hasAppBar
                ? AppBar(
                    automaticallyImplyLeading: showBackButton,
                    leading: _backButton(themedContext),
                    title: LayoutBuilder(
                      builder: (context, constraints) => Semantics(
                        label: 'Andril Hobbies',
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/branding/andril_black_logo.png',
                                width: 28,
                                height: 28,
                                excludeFromSemantics: true,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Andril',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: HobbiesTheme.textDark,
                                ),
                              ),
                              if (constraints.maxWidth >= 170) ...[
                                const SizedBox(width: 20),
                                const Text(
                                  'HOBBIES',
                                  style: TextStyle(
                                    fontSize: 10,
                                    letterSpacing: 1,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF087C55),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    actions: actions,
                    backgroundColor: theme.appBarTheme.backgroundColor,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                  )
                : null,
            body: Stack(
              children: <Widget>[
                // Decorative wave header positioned behind content
                if (showWave)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: waveHeight,
                    child: IgnorePointer(
                      child: ExcludeSemantics(
                        // Preserve the decorative geometry on the soft mint
                        // prototype canvas without a saturated teal block.
                        child: Opacity(
                          opacity: 0.08,
                          child: CustomPaint(
                            painter: TealWavePainter(waveHeight: waveHeight),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),

                // Main screen content area using built-in Scaffold & SafeArea geometry
                SafeArea(
                  top: !hasAppBar,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (title != null)
                        Padding(
                          key: headerKey,
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title!,
                                style: HobbiesTypography.screenTitle.copyWith(
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  height: 1.12,
                                  color: HobbiesTheme.textDark,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Container(
                                width: 34,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Expanded(child: body),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
