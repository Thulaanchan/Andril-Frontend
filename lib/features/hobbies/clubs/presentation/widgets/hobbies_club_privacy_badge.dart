import 'package:flutter/material.dart';

/// Small pill indicator denoting Public or Private club status (CF-06 / CF-07).
class HobbiesClubPrivacyBadge extends StatelessWidget {
  final bool isPrivate;

  const HobbiesClubPrivacyBadge({
    super.key,
    required this.isPrivate,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor = isPrivate
        ? const Color(0xFFEFF6FF) // Soft Blue
        : const Color(0xFFE6FAF4); // Mint
    final Color fgColor = isPrivate
        ? const Color(0xFF1D4ED8) // Deep Blue
        : const Color(0xFF064E3B); // Forest green
    final IconData icon =
        isPrivate ? Icons.lock_outline_rounded : Icons.public_rounded;
    final String text = isPrivate ? 'Private Club' : 'Public Club';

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
