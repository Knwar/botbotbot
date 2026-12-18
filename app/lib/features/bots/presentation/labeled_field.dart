import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

/// A text field with its label above it, as the forms of the design have
/// (Name, Role, What it does).
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.mono = false,
    this.fieldKey,
    this.obscureText = false,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? errorText;
  final String? helperText;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final int? maxLines;
  final int? minLines;

  /// The value in the monospace face (an ID).
  final bool mono;
  final Key? fieldKey;

  /// A secret (an API key): hidden, never suggested.
  final bool obscureText;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final p = DsPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: p.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: fieldKey,
          controller: controller,
          enabled: enabled,
          onChanged: onChanged,
          maxLines: maxLines,
          minLines: minLines,
          textCapitalization: mono || obscureText
              ? TextCapitalization.none
              : TextCapitalization.sentences,
          autocorrect: !mono && !obscureText,
          enableSuggestions: !obscureText,
          obscureText: obscureText,
          keyboardType: keyboardType,
          style: mono
              ? DsTheme.mono(context, size: 15)
              : TextStyle(fontSize: 16, color: p.text),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            helperText: helperText,
            helperMaxLines: 2,
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }
}
