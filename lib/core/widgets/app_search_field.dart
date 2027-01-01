import 'package:flutter/material.dart';
import 'package:streak/core/widgets/app_text_field.dart';

/// Shared search surface: the same filled field and focus border as Mostrar.
class AppSearchField extends StatefulWidget {
  const AppSearchField({super.key, required this.hint, required this.onChanged,
    this.controller, this.autofocus = false});
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final bool autofocus;
  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _owned = TextEditingController();
  TextEditingController get _controller => widget.controller ?? _owned;
  @override
  void dispose() {
    if (widget.controller == null) _owned.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: _controller,
    builder: (context, value, _) => AppTextField(
      hint: widget.hint, controller: _controller, autofocus: widget.autofocus,
      search: true, onChanged: widget.onChanged,
      onClear: value.text.isEmpty ? null : () {
        _controller.clear();
        widget.onChanged('');
      },
    ),
  );
}
