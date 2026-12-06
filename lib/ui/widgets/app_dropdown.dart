import 'package:flutter/material.dart';

/// Satu pilihan di [AppDropdown]. [count] tampil rata kanan (mis. jumlah data).
class AppDropdownItem<T> {
  const AppDropdownItem({required this.value, required this.label, this.count});

  final T value;
  final String label;
  final int? count;
}

/// Dropdown seragam di seluruh aplikasi. Menunya muncul DI BAWAH kolom (bukan
/// menimpanya seperti DropdownButton bawaan), jadi nilai yang sedang dipilih
/// tetap terlihat. Kalau ruang di bawah tidak cukup, menu dibuka ke atas.
class AppDropdown<T> extends StatefulWidget {
  const AppDropdown({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.icon,
    this.label,
    this.height = 48,
    this.backgroundColor,
  });

  final List<AppDropdownItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// Ikon di kiri kolom (mis. ikon filter).
  final IconData? icon;

  /// Teks kecil di atas nilai (untuk kolom berlabel). Kosong = hanya nilai.
  final String? label;
  final double height;
  final Color? backgroundColor;

  @override
  State<AppDropdown<T>> createState() => _AppDropdownState<T>();
}

class _AppDropdownState<T> extends State<AppDropdown<T>> {
  static const double _itemHeight = 46;
  static const double _gap = 6;
  static const double _maxMenuHeight = 300;

  final LayerLink _link = LayerLink();
  OverlayEntry? _entry;
  bool _up = false;

  bool get _open => _entry != null;

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AppDropdown<T> old) {
    super.didUpdateWidget(old);
    _entry?.markNeedsBuild();
  }

  void _toggle() => _open ? _close() : _show();

  void _close() {
    _entry?.remove();
    _entry = null;
    if (mounted) setState(() {});
  }

  void _show() {
    final box = context.findRenderObject() as RenderBox;
    final width = box.size.width;
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height;
    final screenH = MediaQuery.of(context).size.height;
    final menuH = (widget.items.length * _itemHeight + 12).clamp(0, _maxMenuHeight).toDouble();
    final below = screenH - bottom - MediaQuery.of(context).padding.bottom;
    _up = below < menuH + _gap && top > below;

    _entry = OverlayEntry(
      builder: (ctx) => Stack(
        children: [
          // klik di luar menu menutupnya
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _close,
              child: const SizedBox.expand(),
            ),
          ),
          CompositedTransformFollower(
            link: _link,
            showWhenUnlinked: false,
            targetAnchor: _up ? Alignment.topLeft : Alignment.bottomLeft,
            followerAnchor: _up ? Alignment.bottomLeft : Alignment.topLeft,
            offset: Offset(0, _up ? -_gap : _gap),
            child: SizedBox(width: width, child: _menu(ctx, menuH)),
          ),
        ],
      ),
    );
    Overlay.of(context, rootOverlay: false).insert(_entry!);
    setState(() {});
  }

  Widget _menu(BuildContext context, double height) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * (_up ? 6 : -6)), child: child),
      ),
      child: Material(
        color: scheme.surface,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Container(
          constraints: BoxConstraints(maxHeight: height),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: ListView(
            padding: const EdgeInsets.all(6),
            shrinkWrap: true,
            children: [
              for (final it in widget.items)
                _MenuItem(
                  label: it.label,
                  count: it.count,
                  selected: it.value == widget.value,
                  height: _itemHeight - 2,
                  style: text.bodyMedium,
                  onTap: () {
                    _close();
                    if (it.value != widget.value) widget.onChanged(it.value);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    AppDropdownItem<T>? current;
    for (final it in widget.items) {
      if (it.value == widget.value) current = it;
    }
    final accent = _open ? scheme.primary : scheme.onSurfaceVariant;

    return CompositedTransformTarget(
      link: _link,
      child: Semantics(
        button: true,
        expanded: _open,
        label: widget.label,
        child: InkWell(
          onTap: _toggle,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: widget.height,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: widget.backgroundColor ?? scheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _open ? scheme.primary : scheme.outline.withValues(alpha: 0.6),
                width: _open ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 18, color: accent),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.label != null)
                        Text(widget.label!,
                            maxLines: 1,
                            style: text.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant, height: 1.1)),
                      Text(
                        current?.label ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: Icon(Icons.keyboard_arrow_down_rounded, size: 22, color: accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.height,
    this.count,
    this.style,
  });

  final String label;
  final bool selected;
  final int? count;
  final double height;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? scheme.primary.withValues(alpha: 0.10) : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                child: selected ? Icon(Icons.check_rounded, size: 18, color: color) : null,
              ),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style?.copyWith(
                      color: color, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                ),
              ),
              if (count != null)
                Text('$count',
                    style: style?.copyWith(
                        color: selected ? scheme.primary : scheme.onSurfaceVariant,
                        fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
