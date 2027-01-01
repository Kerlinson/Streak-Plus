import 'package:flutter/material.dart';
import 'package:streak/app/theme/app_tokens.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.hint,
    this.controller,
    this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
    this.autofocus = false,
    this.focusNode,
    this.search = false,
    this.onClear,
  });

  final String? hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final TextInputType? keyboardType;
  final bool autofocus;
  final FocusNode? focusNode;
  final bool search;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    );

    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      maxLines: maxLines,
      keyboardType: keyboardType,
      autofocus: autofocus,
      textInputAction: search ? TextInputAction.search : null,
      textCapitalization: search || keyboardType == TextInputType.number
          ? TextCapitalization.none
          : TextCapitalization.sentences,
      style: TextStyle(color: context.colors.onSurface, fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: search ? const Icon(Icons.search) : null,
        suffixIcon: onClear == null ? null : IconButton(tooltip: MaterialLocalizations.of(context).deleteButtonTooltip, icon: const Icon(Icons.close), onPressed: onClear),
        hintStyle: TextStyle(color: context.tokens.muted, fontSize: 16),
        filled: true,
        fillColor: context.colors.surfaceContainerHighest,
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: context.colors.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      ),
    );
  }
}
