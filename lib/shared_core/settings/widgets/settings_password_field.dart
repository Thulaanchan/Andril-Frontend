import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import 'settings_components.dart';

/// Secure password input field matching the finalized SET-03 Security design.
class SettingsPasswordField extends StatefulWidget {
  const SettingsPasswordField({
    super.key,
    required this.label,
    required this.controller,
    this.errorText,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
  });

  final String label;
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;

  @override
  State<SettingsPasswordField> createState() => _SettingsPasswordFieldState();
}

class _SettingsPasswordFieldState extends State<SettingsPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textCol = SettingsStyle.text(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: isDark
                ? Theme.of(context).colorScheme.onSurface
                : const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controller,
          obscureText: _obscured,
          textInputAction: widget.textInputAction,
          onChanged: widget.onChanged,
          style: TextStyle(
            fontSize: 15,
            color: textCol,
          ),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: isDark
                ? Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4)
                : const Color(0xFFF8FAFC),
            hintText: '••••••••',
            hintStyle: const TextStyle(
              letterSpacing: 2.0,
              color: Color(0xFF94A3B8),
            ),
            errorText: widget.errorText,
            errorMaxLines: 2,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: isDark
                    ? Theme.of(context).colorScheme.outlineVariant
                    : const Color(0xFFE2E8F0),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: isDark
                    ? Theme.of(context).colorScheme.outlineVariant
                    : const Color(0xFFE2E8F0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: M2Colors.primaryTeal,
                width: 1.8,
              ),
            ),
            suffixIcon: IconButton(
              tooltip: _obscured ? 'Show password' : 'Hide password',
              icon: Icon(
                _obscured
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: isDark
                    ? Theme.of(context).colorScheme.primary
                    : M2Colors.primaryTeal,
              ),
              onPressed: () => setState(() => _obscured = !_obscured),
            ),
          ),
        ),
      ],
    );
  }
}
