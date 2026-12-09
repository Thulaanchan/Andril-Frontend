import 'package:flutter/material.dart';

/// Keeps external draft resets in sync without recreating the editing field.
class ProfileDraftTextInput extends StatefulWidget {
  const ProfileDraftTextInput({
    super.key,
    required this.value,
    required this.onChanged,
    required this.decoration,
    required this.style,
    this.maxLines = 1,
    this.minLines,
  });
  final String value;
  final ValueChanged<String> onChanged;
  final InputDecoration decoration;
  final TextStyle style;
  final int maxLines;
  final int? minLines;

  @override
  State<ProfileDraftTextInput> createState() => _ProfileDraftTextInputState();
}

class _ProfileDraftTextInputState extends State<ProfileDraftTextInput> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant ProfileDraftTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.value) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: _controller,
        onChanged: widget.onChanged,
        decoration: widget.decoration,
        style: widget.style,
        maxLines: widget.maxLines,
        minLines: widget.minLines,
      );
}
