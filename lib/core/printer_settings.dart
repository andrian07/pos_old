import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PrinterRole {
  pos('roxy_printer_pos'),
  barcode('roxy_printer_barcode');

  final String key;
  const PrinterRole(this.key);
}

/// Pilihan printer per fungsi (struk POS & label barcode), disimpan di
/// SharedPreferences berdasarkan nama printer. Kosong = tampilkan dialog
/// cetak biasa.
class PrinterSettings {
  static Future<String?> saved(PrinterRole role) async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString(role.key);
    return (v == null || v.isEmpty) ? null : v;
  }

  static Future<void> save(PrinterRole role, String? name) async {
    final p = await SharedPreferences.getInstance();
    if (name == null || name.isEmpty) {
      await p.remove(role.key);
    } else {
      await p.setString(role.key, name);
    }
  }

  /// Printer terpasang yang namanya cocok dengan pilihan tersimpan.
  static Future<Printer?> resolve(PrinterRole role) async {
    final name = await saved(role);
    if (name == null) return null;
    try {
      for (final p in await Printing.listPrinters()) {
        if (p.name == name) return p;
      }
    } catch (_) {}
    return null;
  }

  /// Cetak langsung ke printer pilihan; bila belum dipilih / tidak
  /// ditemukan, buka dialog cetak seperti biasa.
  static Future<void> printPdf(
    PrinterRole role, {
    required String name,
    required PdfPageFormat format,
    required Future<Uint8List> Function() build,
  }) async {
    final printer = await resolve(role);
    if (printer != null) {
      final ok = await Printing.directPrintPdf(
        printer: printer,
        name: name,
        format: format,
        onLayout: (_) => build(),
      );
      if (ok) return;
    }
    await Printing.layoutPdf(
      name: name,
      format: format,
      onLayout: (_) => build(),
    );
  }
}

/// Ukuran kertas (mm): lebar struk POS dan ukuran satu label barcode.
/// Nilai dimuat saat aplikasi mulai dan diubah dari halaman Setting.
class PaperSettings {
  static double posWidth = 58;
  static double labelW = 32;
  static double labelH = 18;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    posWidth = p.getDouble('roxy_paper_pos_w') ?? 58;
    labelW = p.getDouble('roxy_paper_label_w') ?? 32;
    labelH = p.getDouble('roxy_paper_label_h') ?? 18;
  }

  static Future<void> save({
    required double pos,
    required double lw,
    required double lh,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('roxy_paper_pos_w', pos);
    await p.setDouble('roxy_paper_label_w', lw);
    await p.setDouble('roxy_paper_label_h', lh);
    posWidth = pos;
    labelW = lw;
    labelH = lh;
  }
}
