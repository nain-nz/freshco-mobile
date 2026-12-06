import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Input kode OTP berupa kotak-kotak terpisah (satu kotak per digit).
///
/// Di bawahnya ada satu TextField tak terlihat yang menampung ketikan, jadi
/// paste, autofill SMS/email (oneTimeCode), dan backspace tetap berfungsi normal.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.enabled = true,
    this.autofocus = true,
    this.onChanged,
    this.onCompleted,
  });

  final TextEditingController controller;
  final int length;
  final bool enabled;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  /// Dipanggil sekali saat semua kotak terisi.
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_rebuild);
    _focus.addListener(_rebuild);
    _focus.onKeyEvent = _onKey; // Ctrl+V / Cmd+V
  }

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    _focus.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  // Tombol back menutup keyboard tapi fokus tetap ada, sehingga requestFocus()
  // saja tidak memunculkan keyboard lagi. Minta keyboard tampil secara eksplisit.
  void _showKeyboard() {
    if (!_focus.hasFocus) _focus.requestFocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.show');
  }

  // Ctrl+V (Windows/Linux/web) atau Cmd+V (macOS): isi kotak dari clipboard.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final isPaste = event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyV &&
        (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed);
    if (!isPaste) return KeyEventResult.ignored;
    _paste();
    return KeyEventResult.handled;
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final digits = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty || !widget.enabled) return;
    final code =
        digits.length > widget.length ? digits.substring(0, widget.length) : digits;
    widget.controller.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
    _onChanged(code);
  }

  void _onChanged(String value) {
    widget.onChanged?.call(value);
    if (value.length == widget.length) widget.onCompleted?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final value = widget.controller.text;
    final activeIndex = value.length.clamp(0, widget.length - 1);

    final stack = Stack(
      alignment: Alignment.center,
      children: [
        // TextField tak terlihat: menerima ketikan, paste, dan autofill.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              keyboardType: TextInputType.number,
              maxLength: widget.length,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              showCursor: false,
              enableInteractiveSelection: false,
              style: const TextStyle(color: Colors.transparent),
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: _onChanged,
            ),
          ),
        ),
        // Kotak-kotak yang terlihat. Ketuk di mana saja untuk memunculkan keyboard.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? _showKeyboard : null,
          onLongPress: widget.enabled ? _paste : null,
          child: LayoutBuilder(
            builder: (context, box) {
              const gap = 8.0;
              final cell = ((box.maxWidth - gap * (widget.length - 1)) / widget.length)
                  .clamp(36.0, 56.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.length, (i) {
                  final filled = i < value.length;
                  final active = _focus.hasFocus && i == activeIndex && widget.enabled;
                  return Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : gap),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      width: cell,
                      height: cell * 1.2,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: filled
                            ? scheme.primaryContainer.withValues(alpha: 0.5)
                            : scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? scheme.primary : scheme.outlineVariant,
                          width: active ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        filled ? value[i] : '',
                        style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        stack,
        const SizedBox(height: 8),
        // HP tidak punya Ctrl+V: tombol ini mengisi kotak dari clipboard.
        TextButton.icon(
          onPressed: widget.enabled ? _paste : null,
          icon: const Icon(Icons.content_paste_rounded, size: 18),
          label: const Text('Tempel kode'),
        ),
      ],
    );
  }
}
