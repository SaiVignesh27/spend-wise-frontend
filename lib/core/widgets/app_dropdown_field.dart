import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Rounded dropdown in the app's input style. Same parameters as before; only the look changed.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.icon,
    this.validator,
    this.menuMaxHeight = 300,
    super.key,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final IconData? icon;
  final FormFieldValidator<T>? validator;
  final double menuMaxHeight;

  static final _radius = BorderRadius.circular(16);

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
        initialValue: value,
        items: items,
        onChanged: onChanged,
        validator: validator,
        isExpanded: true,
        menuMaxHeight: menuMaxHeight,
        borderRadius: _radius,
        dropdownColor: AppColors.surface,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textMuted),
        style: const TextStyle(
            color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textMuted),
          floatingLabelStyle: const TextStyle(
              color: AppColors.primary, fontWeight: FontWeight.w700),
          prefixIcon:
              icon == null ? null : Icon(icon, color: AppColors.textMuted, size: 20),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: _radius,
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: _radius,
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: _radius,
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: _radius,
            borderSide: const BorderSide(color: AppColors.danger),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: _radius,
            borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
          ),
        ),
      );
}
