import 'package:material_ui/material_ui.dart';

import '../../theme/fitai_theme.dart';

/// Reusable dark-mode form input field with consistent styling and validation.
class InputField extends StatelessWidget {
  const InputField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.isDense = false,
  });

  final TextEditingController? controller;
  final String label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final IconData? prefixIcon;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool isDense;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: FitAiColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helperText,
        helperMaxLines: 2,
        errorText: errorText,
        isDense: isDense,
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, color: FitAiColors.textSecondary, size: 20)
            : null,
      ),
    );
  }
}
