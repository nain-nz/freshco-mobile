import 'package:flutter/material.dart';

import 'package:dashboard/core/constants.dart';

/// Warna titik tiap sensor di filter Riwayat. Sama dengan warna garis di Grafik
/// (suhu atas, kiri, kanan, bawah, gas, berat); tema gelap memakai langkah terang.
Color channelColor(String name, {required bool dark}) {
  switch (name) {
    case ChannelNames.suhuAtas:
      return dark ? const Color(0xFF3987E5) : const Color(0xFF2A78D6);
    case ChannelNames.suhuKiri:
      return dark ? const Color(0xFFD95926) : const Color(0xFFEB6834);
    case ChannelNames.suhuKanan:
      return dark ? const Color(0xFF199E70) : const Color(0xFF1BAF7A);
    case ChannelNames.suhuBawah:
      return dark ? const Color(0xFFC98500) : const Color(0xFFEDA100);
    case ChannelNames.gas:
      return dark ? const Color(0xFF9085E9) : const Color(0xFF6250D6);
    case ChannelNames.berat:
      return const Color(0xFF008300);
    default:
      return const Color(0xFF888888);
  }
}
