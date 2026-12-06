import 'package:flutter/material.dart';

/// Kolom cari admin: pencarian dijalankan saat menekan Enter / ikon cari.
class AdminSearchField extends StatefulWidget {
  const AdminSearchField({super.key, required this.hint, required this.onSearch});

  final String hint;
  final ValueChanged<String> onSearch;

  @override
  State<AdminSearchField> createState() => _AdminSearchFieldState();
}

class _AdminSearchFieldState extends State<AdminSearchField> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return TextField(
      controller: _ctrl,
      textInputAction: TextInputAction.search,
      onSubmitted: widget.onSearch,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: widget.hint,
        isDense: true,
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: _ctrl.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () {
                  _ctrl.clear();
                  widget.onSearch('');
                  setState(() {});
                },
              ),
        enabledBorder: border(scheme.outline.withValues(alpha: 0.6)),
        focusedBorder: border(scheme.primary, 1.5),
        border: border(scheme.outline),
      ),
    );
  }
}
