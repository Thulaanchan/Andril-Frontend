import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_theme.dart';

/// Confirmation safeguard before severing a mutual Hobbies connection (CF-05 / H57).
class HobbiesRemoveConnectionDialog extends StatelessWidget {
  final String displayName;

  const HobbiesRemoveConnectionDialog({super.key, required this.displayName});

  static Future<bool> show(
    BuildContext context, {
    required String displayName,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => HobbiesRemoveConnectionDialog(displayName: displayName),
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_remove_connection_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.person_remove_outlined, color: HobbiesTheme.errorColor),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Remove Connection?',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Text(
        'Removing $displayName revokes mutual Hobbies connection access and '
        'disables direct Hobbies chat between both profiles.',
        style: const TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        TextButton(
          key: const Key('hobbies_remove_connection_cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('hobbies_remove_connection_confirm'),
          style: ElevatedButton.styleFrom(
            backgroundColor: HobbiesTheme.errorColor,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Remove'),
        ),
      ],
    );
  }
}
