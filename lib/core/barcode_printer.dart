import 'dart:typed_data';

import 'package:barcode/barcode.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'printer_settings.dart';

import 'package:shared_preferences/shared_preferences.dart';

/// Pengaturan label barcode (disimpan di perangkat, seperti localStorage di web).
class BarcodeSettings {
  /// Geser kolom 1..3 dalam mm.
  List<double> offsets;

  /// Ukuran font dalam px CSS (sama satuan dengan printbarcode.php).
  double nameSize;
  double codeSize;
  double priceSize;

  /// Jumlah label per baris (1..3); lebar kertas = kolom x 32mm.
  int columns;

  BarcodeSettings({
    List<double>? offsets,
    this.nameSize = 5,
    this.codeSize = 5,
    this.priceSize = 6.5,
    this.columns = 3,
  }) : offsets = offsets ?? [0, 0, 0];

  static const _k = 'roxy_barcode_';

  static Future<BarcodeSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return BarcodeSettings(
      offsets: [
        for (var i = 1; i <= 3; i++) p.getDouble('${_k}offset_col$i') ?? 0,
      ],
      nameSize: p.getDouble('${_k}name') ?? 5,
      codeSize: p.getDouble('${_k}code') ?? 5,
      priceSize: p.getDouble('${_k}price') ?? 6.5,
      columns: p.getInt('${_k}columns') ?? 3,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    for (var i = 0; i < 3; i++) {
      await p.setDouble('${_k}offset_col${i + 1}', offsets[i]);
    }
    await p.setDouble('${_k}name', nameSize);
    await p.setDouble('${_k}code', codeSize);
    await p.setDouble('${_k}price', priceSize);
    await p.setInt('${_k}columns', columns);
  }
}

/// Cetak label barcode: 3 kolom per baris, kertas 96mm x 18mm
/// (sama dengan views/pages/printbarcode.php di versi web).
class BarcodePrinter {
  static double get cellW => PaperSettings.labelW; // mm
  static double get cellH => PaperSettings.labelH; // mm
  static double get barcodeW => (cellW - 4).clamp(10, 200).toDouble(); // mm
  static double get barcodeH => cellH * 6.5 / 18; // mm

  /// 1 px CSS = 0.2646 mm = 0.75 pt.
  static const double pxToPt = 0.75;

  /// Web: panjang 11/12 angka -> UPC-A, selain itu Code 128.
  static Barcode barcodeFor(String code) {
    final numeric = RegExp(r'^\d+$').hasMatch(code);
    if (numeric && (code.length == 11 || code.length == 12)) {
      return Barcode.upcA();
    }
    return Barcode.code128();
  }

  static String rupiah(int price) =>
      'Rp. ${NumberFormat('#,##0', 'en_US').format(price)}';

  static pw.Widget _label(
    String name,
    String code,
    int price,
    BarcodeSettings s,
  ) {
    pw.Widget text(String t, double px, {bool bold = false}) => pw.Text(
      t,
      maxLines: 1,
      overflow: pw.TextOverflow.clip,
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        fontSize: px * pxToPt,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      ),
    );
    return pw.Container(
      width: cellW * PdfPageFormat.mm,
      height: cellH * PdfPageFormat.mm,
      padding: const pw.EdgeInsets.all(0.5 * PdfPageFormat.mm),
      child: pw.Column(
        mainAxisAlignment: pw.MainAxisAlignment.center,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          text(name, s.nameSize),
          pw.SizedBox(height: 0.3 * PdfPageFormat.mm),
          pw.BarcodeWidget(
            barcode: barcodeFor(code),
            data: code,
            width: barcodeW * PdfPageFormat.mm,
            height: barcodeH * PdfPageFormat.mm,
            drawText: false,
          ),
          text(code, s.codeSize),
          text(rupiah(price), s.priceSize, bold: true),
        ],
      ),
    );
  }

  static Future<void> printLabels({
    required String name,
    required String code,
    required int price,
    required int qty,
    required BarcodeSettings settings,
  }) async {
    final format = PdfPageFormat(
      cellW * 3 * PdfPageFormat.mm,
      cellH * PdfPageFormat.mm,
    );
    final doc = pw.Document();
    var printed = 0;
    while (printed < qty) {
      final cells = <pw.Widget>[];
      for (var i = 0; i < settings.columns && printed < qty; i++, printed++) {
        cells.add(
          pw.Positioned(
            left: (i * cellW + settings.offsets[i]) * PdfPageFormat.mm,
            top: 0,
            child: _label(name, code, price, settings),
          ),
        );
      }
      doc.addPage(
        pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Stack(children: cells),
        ),
      );
    }
    await PrinterSettings.printPdf(
      PrinterRole.barcode,
      name: 'Barcode $code',
      format: format,
      build: () async => Uint8List.fromList(await doc.save()),
    );
  }
}
