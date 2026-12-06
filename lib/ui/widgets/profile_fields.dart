import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:dashboard/ui/admin/admin_format.dart';
import 'package:dashboard/ui/widgets/app_widgets.dart' show FieldIcon, SvgIcon;

/// Tanggal untuk API: YYYY-MM-DD.
String formatApiDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Hanya angka, +, spasi, dan strip (dipakai form Daftar dan tab Edit Profil).
final TextInputFormatter phoneInputFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s\-]'));

String? validatePhone(String? v) {
  final s = (v ?? '').replaceAll(RegExp(r'[\s\-.()]'), '');
  if (s.isEmpty) return 'Nomor HP wajib diisi';
  final digits = s.startsWith('+') ? s.substring(1) : s;
  if (!RegExp(r'^\d+$').hasMatch(digits)) return 'Nomor HP hanya boleh berisi angka';
  if (digits.length < 9 || digits.length > 15) return 'Nomor HP harus 9-15 digit';
  return null;
}

String? validateAddress(String? v) {
  final s = (v ?? '').trim();
  if (s.length < 5) return 'Alamat minimal 5 karakter';
  if (s.length > 255) return 'Alamat maksimal 255 karakter';
  return null;
}

/// Tiga isian data diri: nomor HP, tanggal lahir (pemilih tanggal), alamat.
/// Dipakai di form Daftar dan dialog Data diri. Harus berada di dalam [Form].
class ProfileFields extends StatelessWidget {
  const ProfileFields({
    super.key,
    required this.phone,
    required this.address,
    required this.birthDate,
    required this.onBirthDate,
  });

  final TextEditingController phone;
  final TextEditingController address;
  final DateTime? birthDate;
  final ValueChanged<DateTime> onBirthDate;

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: birthDate ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: now,
      helpText: 'Tanggal lahir',
    );
    if (picked != null) onBirthDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: [phoneInputFormatter],
          maxLength: 20,
          decoration: const InputDecoration(
            hintText: 'Nomor HP',
            counterText: '',
            prefixIcon: FieldIcon('phone'),
          ),
          validator: validatePhone,
        ),
        const SizedBox(height: 14),
        FormField<DateTime>(
          initialValue: birthDate,
          validator: (_) => birthDate == null ? 'Tanggal lahir wajib diisi' : null,
          builder: (state) => InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _pick(context),
            child: InputDecorator(
              decoration: InputDecoration(
                hintText: 'Tanggal lahir',
                prefixIcon: const FieldIcon('calendar'),
                errorText: state.errorText,
              ),
              isEmpty: birthDate == null,
              child: Text(birthDate == null ? '' : fmtDate(birthDate!)),
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: address,
          keyboardType: TextInputType.streetAddress,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          minLines: 2,
          maxLines: 3,
          maxLength: 255,
          decoration: const InputDecoration(
            hintText: 'Alamat lengkap',
            counterText: '',
            // Ikon rata atas, sejajar dengan baris pertama teks (bukan di tengah kotak).
            prefixIcon: Align(
              alignment: Alignment.topCenter,
              widthFactor: 1.0,
              heightFactor: 1.0,
              child: Padding(
                padding: EdgeInsets.only(top: 3),
                child: SvgIcon('map', size: 22),
              ),
            ),
          ),
          validator: validateAddress,
        ),
      ],
    );
  }
}
