import 'package:flutter/material.dart';

/// Material 3 theme pusat. Ubah [seed] untuk mengganti warna seluruh aplikasi.
class AppTheme {
  static const Color seed = brand;

  /// Warna utama, disamakan dengan halaman login.
  static const Color brand = Color(0xFF0B63CE);
  static const Color brandLight = Color(0xFF2196F3);
  static const Color pageBlue = Color(0xFFC0E1FE);
  static const Color fieldFill = Color(0xFFF0F8FF);
  static const Color fieldBorder = Color(0xFFBFDFF8);
  static const Color title = Color(0xFF0F2A3A);

  /// Aksen semantik di luar skema seed, supaya terbaca sama di mode terang/gelap
  /// (status online/offline, alert, chip).
  static const Color positive = Color(0xFF15803D);
  static const Color negative = Color(0xFFB3261E);
  static const Color warning = Color(0xFFB45309);
  static const Color info = Color(0xFF1D4ED8);

  /// Ujung skala warna heatmap suhu (dingin -> hangat).
  static const Color cold = Color(0xFF38BDF8);
  static const Color hot = Color(0xFFF97316);

  /// Palet peta suhu (derajat C -> warna): biru -> cyan -> hijau -> kuning ->
  /// oranye -> merah. Dipakai bersama oleh gauge Dashboard dan heatmap Visual,
  /// supaya satu warna selalu berarti satu suhu di seluruh aplikasi.
  static const List<(double, Color)> heatStops = <(double, Color)>[
    (0.0, Color(0xFF2563EB)),
    (6.0, Color(0xFF06B6D4)),
    (12.0, Color(0xFF22C55E)),
    (20.0, Color(0xFFFACC15)),
    (26.0, Color(0xFFF97316)),
    (32.0, Color(0xFFDC2626)),
  ];

  /// Warna untuk suhu [t] (di luar rentang palet dipotong ke ujungnya).
  static Color heat(double t) {
    if (t <= heatStops.first.$1) return heatStops.first.$2;
    for (var i = 1; i < heatStops.length; i++) {
      final a = heatStops[i - 1];
      final b = heatStops[i];
      if (t <= b.$1) {
        return Color.lerp(a.$2, b.$2, (t - a.$1) / (b.$1 - a.$1))!;
      }
    }
    return heatStops.last.$2;
  }

  /// Daftar warna merata dari [min] ke [max] (untuk gradien gauge suhu).
  static List<Color> heatSpectrum(double min, double max, {int steps = 24}) =>
      <Color>[
        for (var i = 0; i <= steps; i++) heat(min + (max - min) * i / steps),
      ];

  static ThemeData light() => _base(
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light)
            .copyWith(primary: brand, onPrimary: Colors.white),
      );

  static ThemeData dark() => _base(
        ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.dark)
            .copyWith(
          surface: const Color(0xFF08121E),
          surfaceContainerHigh: const Color(0xFF112236),
        ),
      );

  static ThemeData _base(ColorScheme scheme) {
    final dark = scheme.brightness == Brightness.dark;
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );
    final idle = dark ? scheme.outlineVariant : fieldBorder;
    final focus = dark ? scheme.primary : brandLight;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: scheme.onSurface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        disabledElevation: 0,
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        extendedTextStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        selectedColor: scheme.secondaryContainer,
        checkmarkColor: scheme.onSecondaryContainer,
        labelStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSecondaryContainer,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.5)
            : fieldFill,
        prefixIconColor: dark ? scheme.onSurfaceVariant : brandLight,
        hintStyle: TextStyle(
          fontFamily: 'Roboto',
          color: scheme.onSurfaceVariant,
        ),
        border: inputBorder(idle),
        enabledBorder: inputBorder(idle),
        focusedBorder: inputBorder(focus, 1.6),
        errorBorder: inputBorder(scheme.error),
        focusedErrorBorder: inputBorder(scheme.error, 1.6),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.4),
        thickness: 1,
        space: 1,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: scheme.surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurfaceVariant,
        selectedLabelStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 12),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.secondaryContainer,
        elevation: 0,
        labelTextStyle: const WidgetStatePropertyAll<TextStyle>(
          TextStyle(
            fontFamily: 'Roboto',
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
