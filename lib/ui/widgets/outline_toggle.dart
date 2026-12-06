import 'package:flutter/material.dart';

/// Toggle buatan sendiri dengan susunan: bulat | teks | bulat.
/// Teks (OFF / ON) selalu di tengah. Bulat kiri = posisi OFF, bulat kanan = posisi ON.
/// Hanya ada satu bulat yang berpindah: kiri saat OFF, kanan saat ON.
/// Warna: abu-abu saat mati, warna utama saat hidup.
class OutlineToggle extends StatelessWidget {
  const OutlineToggle({super.key, required this.value, required this.onChanged});

  final bool value;

  /// null = nonaktif (diredupkan dan tidak bisa disentuh).
  final ValueChanged<bool>? onChanged;

  static const double _w = 62;
  static const double _h = 30;
  static const double _border = 2;
  static const double _dot = 14;
  static const double _pad = 3; // jarak bola ke garis tepi (di dalam)

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onChanged != null;

    return Semantics(
      toggled: value,
      enabled: enabled,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          // tinggi 48 supaya area sentuh cukup besar
          child: SizedBox(
            width: _w,
            height: 48,
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(end: value ? 1.0 : 0.0),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) {
                  final color = Color.lerp(scheme.outline, scheme.primary, t)!;
                  const inner = _w - _border * 2;
                  const travel = inner - _pad * 2 - _dot;
                  const slotTop = (_h - _border * 2 - _dot) / 2;

                  return Container(
                    width: _w,
                    height: _h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_h),
                      border: Border.all(color: color, width: _border),
                    ),
                    child: Stack(
                      children: [
                        // teks di tengah
                        Positioned.fill(
                          left: _pad + _dot,
                          right: _pad + _dot,
                          child: Center(
                            child: Text(
                              value ? 'ON' : 'OFF',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                                color: color,
                              ),
                            ),
                          ),
                        ),
                        // satu bulat yang bergeser kiri (OFF) <-> kanan (ON)
                        Positioned(
                          left: _pad + travel * t,
                          top: slotTop,
                          child: Container(
                            width: _dot,
                            height: _dot,
                            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
