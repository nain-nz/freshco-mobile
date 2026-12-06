import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:dashboard/core/constants.dart';
import 'package:dashboard/core/theme.dart';
import 'package:dashboard/data/models/alert.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart';

/// Warna aksen per kelompok: gas merah, suhu oranye, berat biru.
/// Tema gelap memakai langkah yang lebih terang supaya tetap terbaca.
Color alertAccent(AlertGroup g, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  switch (g) {
    case AlertGroup.gas:
      return dark ? const Color(0xFFFF8A80) : AppTheme.negative;
    case AlertGroup.suhu:
      return dark ? const Color(0xFFFBA85E) : AppTheme.warning;
    case AlertGroup.berat:
      return dark ? const Color(0xFF9DB8FF) : AppTheme.info;
    case AlertGroup.lain:
      return dark ? const Color(0xFFBFC8CE) : const Color(0xFF40484D);
  }
}

/// Nama ikon SVG (assets/icons) per kelompok; sama dengan yang dipakai Dashboard
/// (gas = flame, suhu = thermometer, berat = scale).
String alertIconName(AlertGroup g) {
  switch (g) {
    case AlertGroup.gas:
      return 'flame';
    case AlertGroup.suhu:
      return 'thermometer';
    case AlertGroup.berat:
      return 'scale';
    case AlertGroup.lain:
      return 'info';
  }
}

String alertGroupLabel(AlertGroup g) {
  switch (g) {
    case AlertGroup.gas:
      return 'Gas';
    case AlertGroup.suhu:
      return 'Suhu';
    case AlertGroup.berat:
      return 'Berat';
    case AlertGroup.lain:
      return 'Lainnya';
  }
}

/// Nama sensor yang memicu alert (mis. "Suhu bawah"); kalau kosong, nama kelompok.
String alertChannelLabel(Alert a) =>
    a.channel.isEmpty ? alertGroupLabel(a.group) : ChannelNames.label(a.channel);

String _thousands(int v) => v
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');

/// Nilai sensor saat alert, mis. "14,2 °C", "2.650 ADC", "1.240 g". Kosong kalau tidak ada.
String alertValueText(Alert a) {
  final v = a.value;
  if (v == null) return '';
  var unit = ChannelNames.unit(a.channel);
  if (unit.isEmpty) {
    switch (a.group) {
      case AlertGroup.gas:
        unit = 'ADC';
      case AlertGroup.suhu:
        unit = '°C';
      case AlertGroup.berat:
        unit = 'g';
      case AlertGroup.lain:
        break;
    }
  }
  final n = a.group == AlertGroup.suhu
      ? v.toStringAsFixed(1).replaceAll('.', ',')
      : _thousands(v.round());
  return unit.isEmpty ? n : '$n $unit';
}

/// Hari ini: waktu relatif ("2 mnt lalu"). Hari lain: jam saja.
String alertTimeLabel(DateTime t, DateTime now) {
  final sameDay = t.year == now.year && t.month == now.month && t.day == now.day;
  if (!sameDay) return kHourMinute.format(t);
  final d = now.difference(t);
  if (d.inMinutes < 1) return 'Baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  return '${d.inHours} jam lalu';
}

/// Judul kelompok tanggal: "Hari ini", "Kemarin", atau dd/MM/yyyy.
String alertDayLabel(DateTime t, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final diff = today.difference(day).inDays;
  if (diff <= 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return DateFormat('dd/MM/yyyy').format(t);
}
