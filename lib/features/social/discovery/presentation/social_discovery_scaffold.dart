import 'package:flutter/material.dart';
import '../../../../app/themes/social/social_prototype_theme.dart';

/// M5-only source-derived frame. Navigation remains with the authorized Social shell.
class SocialDiscoveryScaffold extends StatelessWidget {
  final Widget body;
  final Widget? footer;
  final Widget? leading;
  final PreferredSizeWidget? appBar;
  final Color? backgroundColor;
  final String title;
  final String? subtitle;
  final double? mediaHeight;
  const SocialDiscoveryScaffold(
      {super.key,
      required this.body,
      this.footer,
      this.leading,
      this.appBar,
      this.backgroundColor,
      this.title = '',
      this.subtitle,
      this.mediaHeight});
  @override
  Widget build(BuildContext context) {
    final bar = appBar;
    final actions = bar is AppBar ? bar.actions : null;
    final effectiveLeading = leading ??
        (bar is AppBar ? bar.leading : null) ??
        (bar is AppBar &&
                bar.automaticallyImplyLeading &&
                Navigator.of(context).canPop()
            ? const BackButton()
            : null);
    final prototypeTheme = SocialPrototypeTheme.lightTheme;
    return Theme(
        data: prototypeTheme.copyWith(
          textTheme: prototypeTheme.textTheme.apply(fontFamily: 'Roboto'),
          elevatedButtonTheme: ElevatedButtonThemeData(
              style: prototypeTheme.elevatedButtonTheme.style?.copyWith(
                  textStyle: const WidgetStatePropertyAll(TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .3)))),
          outlinedButtonTheme: OutlinedButtonThemeData(
              style: prototypeTheme.outlinedButtonTheme.style?.copyWith(
                  textStyle: const WidgetStatePropertyAll(TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .3)))),
        ),
        child: Scaffold(
            backgroundColor: SocialPrototypeColors.creamBackground,
            body: SocialPrototypeBackground(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  SafeArea(
                      bottom: false,
                      child: SizedBox(
                          height: 60,
                          child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(children: [
                                if (effectiveLeading != null)
                                  effectiveLeading
                                else
                                  Image.asset(
                                      'assets/profile/social_black_logo.png',
                                      height: 32,
                                      semanticLabel: 'ANDRIL'),
                                const Spacer(),
                                if (actions != null) ...actions,
                              ])))),
                  if (title.isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: const TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -.3,
                                      color:
                                          SocialPrototypeColors.textPrimary)),
                              if (subtitle != null) ...[
                                const SizedBox(height: 4),
                                Text(subtitle!,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        color: SocialPrototypeColors
                                            .textSecondary))
                              ],
                            ])),
                  if (bar is AppBar && bar.title is Column)
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: bar.title),
                  Expanded(
                      child: mediaHeight == null
                          ? body
                          : SingleChildScrollView(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    ClipRRect(
                                        borderRadius: BorderRadius.circular(24),
                                        child: SizedBox(
                                            height: mediaHeight,
                                            child: ColoredBox(
                                                color: backgroundColor ??
                                                    Colors.transparent,
                                                child: body))),
                                    if (footer != null) footer!
                                  ]))),
                ]))));
  }
}

/// Original compact saved/search row, with current approved media references and callbacks.
class SocialPrototypeMemberRow extends StatelessWidget {
  final String name, location;
  final String? photoUrl;
  final VoidCallback? onTap, onRemove;
  final bool verified;
  const SocialPrototypeMemberRow(
      {super.key,
      required this.name,
      required this.location,
      this.photoUrl,
      this.onTap,
      this.onRemove,
      this.verified = false});
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: SocialPrototypeColors.borderLight),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .03),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ]),
      child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                            width: 64,
                            height: 64,
                            child: photoUrl == null
                                ? _fallback()
                                : Image.network(photoUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        _fallback()))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: SocialPrototypeColors.textPrimary)),
                          const SizedBox(height: 4),
                          Text(location,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: SocialPrototypeColors.textMuted))
                        ])),
                    if (verified)
                      const Icon(Icons.verified,
                          size: 18, color: SocialPrototypeColors.primaryPurple),
                    if (onRemove != null)
                      IconButton(
                          tooltip: 'Remove bookmark',
                          onPressed: onRemove,
                          icon: const Icon(Icons.bookmark_remove_rounded,
                              color: SocialPrototypeColors.copperAccent)),
                    if (onRemove == null)
                      const Icon(Icons.chevron_right_rounded,
                          color: SocialPrototypeColors.primaryPurple),
                  ])))));
  Widget _fallback() => const ColoredBox(
      color: SocialPrototypeColors.lavenderTint,
      child: Icon(Icons.person, color: SocialPrototypeColors.primaryPurple));
}

class SocialPrototypeCandidateCard extends StatelessWidget {
  final String name, location;
  final String? photoUrl;
  final VoidCallback? onTap;
  const SocialPrototypeCandidateCard(
      {super.key,
      required this.name,
      required this.location,
      this.photoUrl,
      this.onTap});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) => Semantics(
          label: name,
          button: true,
          child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SocialPrototypeColors.borderLight),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: .04),
                        blurRadius: 10,
                        offset: const Offset(0, 4))
                  ]),
              child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(18),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: SizedBox(
                                    height: ((constraints.maxWidth - 16) / 1.55).clamp(
                                        0.0,
                                        (constraints.maxHeight - 120)
                                            .clamp(0.0, double.infinity)),
                                    child: photoUrl == null
                                        ? const ColoredBox(
                                            color: SocialPrototypeColors
                                                .lavenderTint,
                                            child: Icon(Icons.person_rounded,
                                                size: 40,
                                                color: SocialPrototypeColors
                                                    .iconInactive))
                                        : Image.network(photoUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const ColoredBox(
                                                    color: SocialPrototypeColors
                                                        .lavenderTint,
                                                    child: Icon(Icons.person_rounded,
                                                        size: 40))))),
                            const SizedBox(height: 8),
                            Text(name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: SocialPrototypeColors.textPrimary)),
                            Text(location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    color: SocialPrototypeColors.textMuted)),
                            const Spacer(),
                            SizedBox(
                                height: 48,
                                child: ElevatedButton(
                                    onPressed: onTap,
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF260066),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: const StadiumBorder(),
                                        padding: EdgeInsets.zero),
                                    child: const Text('View profile',
                                        style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700)))),
                          ]))))));
}

/// Source dropdown-card behavior; supplied controls retain approved catalog and draft logic.
class SocialPrototypeDisclosure extends StatefulWidget {
  final String title, value;
  final Widget child;
  const SocialPrototypeDisclosure(
      {super.key,
      required this.title,
      required this.value,
      required this.child});
  @override
  State<SocialPrototypeDisclosure> createState() =>
      _SocialPrototypeDisclosureState();
}

class _SocialPrototypeDisclosureState extends State<SocialPrototypeDisclosure> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: SocialPrototypeColors.borderLight)),
      child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => expanded = !expanded),
                child: Semantics(
                    button: true,
                    toggled: expanded,
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(children: [
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(widget.title,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            SocialPrototypeColors.textPrimary)),
                                const SizedBox(height: 4),
                                Text(
                                    widget.value.isEmpty
                                        ? 'Choose'
                                        : widget.value,
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: SocialPrototypeColors
                                            .textSecondary))
                              ])),
                          Icon(
                              expanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: SocialPrototypeColors.primaryPurple)
                        ])))),
            AnimatedSize(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: expanded
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: widget.child)
                    : const SizedBox.shrink()),
          ])));
}
