const List<String> _bulan = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// 12 Nov
String fmtDayMonth(DateTime d) => '${_two(d.day)} ${_bulan[d.month - 1]}';

/// 12 Nov 2026
String fmtDate(DateTime d) => '${fmtDayMonth(d)} ${d.year}';

/// 12/11/2026 · 14:02
String fmtDateTime(DateTime d) =>
    '${_two(d.day)}/${_two(d.month)}/${d.year} · ${_two(d.hour)}:${_two(d.minute)}';

/// Umur (tahun penuh) pada tanggal [now].
int ageOf(DateTime birth, [DateTime? now]) {
  final n = now ?? DateTime.now();
  var age = n.year - birth.year;
  if (n.month < birth.month || (n.month == birth.month && n.day < birth.day)) age--;
  return age;
}

/// 14 Mei 2003 (23 th)
String fmtBirth(DateTime d) => '${fmtDate(d)} (${ageOf(d)} th)';
