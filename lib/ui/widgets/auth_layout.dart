import 'package:flutter/material.dart';

import 'package:dashboard/core/theme.dart';

/// Rasio gambar header (860 x 748) dan titik mulai form di bawah lengkungan.
const double _headerRatio = 748 / 860;
const double _formStart = 0.84;

/// Rasio gambar dekorasi bawah (860 x 306) dan ruang kosong di atasnya agar
/// isi form tidak tertutup lengkungan.
const double _bottomRatio = 306 / 860;
const double _bottomClear = 0.58;

/// Jarak kartu putih dari tepi layar (sesuai gambar header: 25 dari 860 px).
const double _cardInset = 25 / 860;
/// Kerangka halaman login, daftar, dan lupa/reset password: gambar header,
/// kartu bergelombang, isi form, dan dekorasi bawah.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.formKey,
    required this.title,
    required this.children,
    this.onBack,
  });

  final GlobalKey<FormState> formKey;
  final String title;
  final List<Widget> children;

  /// Kalau diisi, tombol kembali tampil di pojok kiri atas.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = dark ? scheme.surfaceContainerHigh : Colors.white;
    final pageColor = dark ? scheme.surface : AppTheme.pageBlue;

    return Scaffold(
      backgroundColor: pageColor,
      body: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 480, minHeight: box.maxHeight),
              child: LayoutBuilder(
                builder: (context, c) {
                  final headerH = c.maxWidth * _headerRatio;
                  final bottomH = c.maxWidth * _bottomRatio;
                  final inset = c.maxWidth * _cardInset;
                  return ColoredBox(
                    color: pageColor,
                    child: Stack(
                      children: [
                        // kartu di lapisan paling belakang
                        Positioned(
                          top: headerH * 0.7,
                          left: inset,
                          right: inset,
                          bottom: 0,
                          child: ClipPath(
                            clipper: const _CardTopClipper(),
                            child: ColoredBox(color: cardColor),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Image.asset(
                            dark
                                ? 'assets/images/login_header_dark.png'
                                : 'assets/images/login_header.png',
                            width: c.maxWidth,
                            height: headerH,
                            fit: BoxFit.fill,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                              inset + 22,
                              headerH * _formStart + 32,
                              inset + 22,
                              bottomH * _bottomClear + 8),
                          child: Form(
                            key: formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: text.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: dark ? null : AppTheme.title,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ...children,
                              ],
                            ),
                          ),
                        ),
                        // menutup bagian bawah kartu agar tampak bergelombang
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: IgnorePointer(
                            child: Image.asset(
                              dark
                                  ? 'assets/images/login_bottom_dark.png'
                                  : 'assets/images/login_bottom.png',
                              width: c.maxWidth,
                              height: bottomH,
                              fit: BoxFit.fill,
                            ),
                          ),
                        ),
                        if (onBack != null)
                          Positioned(
                            top: 0,
                            left: 0,
                            child: SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: IconButton.filledTonal(
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  onPressed: onBack,
                                ),
                              ),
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

/// Membulatkan pojok atas kartu; angka mengikuti login_header.png (860 x 748).
class _CardTopClipper extends CustomClipper<Path> {
  const _CardTopClipper();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final u = w / 810; // lebar kartu pada desain = 860 - 2 * 25
    double y(double imageY) => (imageY - 748 * 0.7) * u;

    return Path()
      ..moveTo(0, size.height)
      ..lineTo(0, y(710))
      ..quadraticBezierTo(0, y(648), 65 * u, y(610)) // pojok kiri
      ..lineTo(65 * u, 0)
      ..lineTo(w - 85 * u, 0)
      ..lineTo(w - 85 * u, y(615))
      ..quadraticBezierTo(w, y(624), w, y(710)) // pojok kanan
      ..lineTo(w, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_CardTopClipper oldClipper) => false;
}

/// Tombol utama biru bergradasi.
class AuthButton extends StatelessWidget {
  const AuthButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;

  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: loading ? 0.75 : 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.brandLight, AppTheme.brand],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppTheme.brand.withAlpha(70),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: loading ? null : onPressed,
            child: SizedBox(
              height: 54,
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
