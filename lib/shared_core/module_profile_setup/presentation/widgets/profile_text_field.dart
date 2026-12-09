import 'package:flutter/material.dart';
import 'profile_draft_text_input.dart';
import '../../../onboarding/presentation/localization/onboarding_localizations.dart';
import '../../domain/models/display_name_availability_state.dart';

/// Reusable display name text input component.
class ProfileTextField extends StatelessWidget {
  const ProfileTextField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.helperText,
    this.initialValue = '',
    this.errorText,
    this.availabilityState = DisplayNameAvailabilityState.none,
    required this.primaryColor,
    required this.onChanged,
    this.onRetry,
  });

  final String label;
  final String placeholder;
  final String helperText;
  final String initialValue;
  final String? errorText;
  final DisplayNameAvailabilityState availabilityState;
  final Color primaryColor;
  final ValueChanged<String> onChanged;
  final VoidCallback? onRetry;

  Widget? _buildSuffixIcon() {
    switch (availabilityState) {
      case DisplayNameAvailabilityState.checking:
        return const SizedBox(
          width: 20,
          height: 20,
          child: Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2.0),
            ),
          ),
        );
      case DisplayNameAvailabilityState.available:
        return const Icon(
          Icons.check_circle_rounded,
          color: Color(0xFF16A34A),
          size: 20,
        );
      case DisplayNameAvailabilityState.unavailable:
        return const Icon(
          Icons.cancel_rounded,
          color: Color(0xFFDC2626),
          size: 20,
        );
      case DisplayNameAvailabilityState.serviceUnavailable:
        return const Icon(
          Icons.info_outline_rounded,
          color: Color(0xFFD97706),
          size: 20,
        );
      case DisplayNameAvailabilityState.none:
      case DisplayNameAvailabilityState.invalid:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = OnboardingLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),

        // Text Field
        ProfileDraftTextInput(
          value: initialValue,
          onChanged: onChanged,
          style: const TextStyle(
            fontSize: 15,
            color: Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: const TextStyle(
              fontSize: 14,
              color: Color(0xFF94A3B8),
            ),
            suffixIcon: _buildSuffixIcon(),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: errorText != null
                    ? const Color(0xFFDC2626)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color:
                    errorText != null ? const Color(0xFFDC2626) : primaryColor,
                width: 1.5,
              ),
            ),
          ),
        ),

        if (availabilityState == DisplayNameAvailabilityState.checking)
          Text(l10n.displayNameChecking),
        if (availabilityState == DisplayNameAvailabilityState.available)
          Text(l10n.displayNameAvailable),
        if (availabilityState ==
            DisplayNameAvailabilityState.serviceUnavailable) ...[
          Text(l10n.profileAvailabilityUnavailable),
          TextButton(onPressed: onRetry, child: Text(l10n.retryButton)),
        ],
        // Supporting description or error
        const SizedBox(height: 6),
        if (errorText != null)
          Text(
            errorText!,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFDC2626),
              fontWeight: FontWeight.w500,
            ),
          )
        else
          Text(
            helperText,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
      ],
    );
  }
}
