import 'package:flutter/material.dart';

/// Small pill indicator denoting Public, Private, or Unavailable club privacy status (CF-06 / CF-07).
class HobbiesClubPrivacyBadge extends StatelessWidget {
  final bool? isPrivate;

  const HobbiesClubPrivacyBadge({
    super.key,
    required this.isPrivate,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor;
    final Color fgColor;
    final IconData icon;
    final String text;

    if (isPrivate == null) {
      bgColor = const Color(0xFFF1F5F9);
      fgColor = const Color(0xFF475569);
      icon = Icons.help_outline_rounded;
      text = 'Privacy Unavailable';
    } else if (isPrivate!) {
      bgColor = const Color(0xFFEFF6FF); // Soft Blue
      fgColor = const Color(0xFF1D4ED8); // Deep Blue
      icon = Icons.lock_outline_rounded;
      text = 'Private Club';
    } else {
      bgColor = const Color(0xFFE6FAF4); // Mint
      fgColor = const Color(0xFF064E3B); // Forest green
      icon = Icons.public_rounded;
      text = 'Public Club';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 12.0, color: fgColor),
          const SizedBox(width: 4.0),
          Text(
            text,
            style: TextStyle(
              fontSize: 10.0,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
