import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// PHP/MySQL mengirim angka sebagai string ("50000"). Normalisasi ke int.
int asInt(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  final s = v.toString().trim();
  return int.tryParse(s) ?? double.tryParse(s)?.toInt() ?? 0;
}

String asStr(dynamic v) => v == null ? '' : v.toString();

final NumberFormat _idFmt = NumberFormat('#,##0', 'id_ID');
final NumberFormat _phpFmt = NumberFormat('#,##0', 'en_US');

/// Format layar POS (Intl id-ID di web): "Rp 12.000".
String rupiah(num n) => 'Rp ${_idFmt.format(n)}';

/// Format PHP `'Rp. '.number_format($n)` yang dipakai tabel & struk: "Rp. 12,000".
String rpPhp(dynamic v) => 'Rp. ${_phpFmt.format(asInt(v))}';

String numPhp(dynamic v) => _phpFmt.format(asInt(v));

/// PHP date_format($date, "d-M-Y") => 05-Dec-2026
String dateDMY(dynamic v) {
  final d = parseDate(v);
  if (d == null) return asStr(v);
  return DateFormat('dd-MMM-yyyy', 'en_US').format(d);
}

DateTime? parseDate(dynamic v) {
  if (v == null) return null;
  return DateTime.tryParse(v.toString());
}

String ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

/// Nilai respon sukses dari endpoint lama: code bisa 200 (int) atau '200' (string).
bool isOk(dynamic res) => res is Map && asInt(res['code']) == 200;

String msgOf(dynamic res, [String fallback = 'Terjadi kesalahan']) {
  if (res is Map && res['msg'] is String && (res['msg'] as String).isNotEmpty) {
    return res['msg'] as String;
  }
  return fallback;
}

/// Angka pada kolom isian: ketikan diformat ribuan ("160.000"), kursor tetap di akhir.
class ThousandsFormatter extends TextInputFormatter {
  const ThousandsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = _idFmt.format(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Ambil angka dari teks berformat ("160.000" -> 160000).
int parseDigits(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Harga bertitik ribuan gaya Indonesia dengan awalan "Rp. ": "Rp. 20.000".
String rpId(dynamic v) => 'Rp. ${_idFmt.format(asInt(v))}';
