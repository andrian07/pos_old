import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'printer_settings.dart';

import 'util.dart';

/// Struk thermal 58mm, mengikuti layout views/pages/invoice.php,
/// printreportview.php dan printdatareportview.php.
class ReceiptPrinter {
  static PdfPageFormat get _format => PdfPageFormat(
    PaperSettings.posWidth * PdfPageFormat.mm,
    double.infinity,
    marginLeft: 2 * PdfPageFormat.mm,
    marginRight: 2 * PdfPageFormat.mm,
    marginTop: 2 * PdfPageFormat.mm,
    marginBottom: 15 * PdfPageFormat.mm,
  );

  static const double _fs = 8;

  static pw.TextStyle _s({bool bold = false, double size = _fs}) =>
      pw.TextStyle(
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
      );

  static pw.Widget _line() => pw.Container(
    margin: const pw.EdgeInsets.symmetric(vertical: 2),
    decoration: const pw.BoxDecoration(
      border: pw.Border(
        top: pw.BorderSide(width: 1, style: pw.BorderStyle.dashed),
      ),
    ),
  );

  static pw.Widget _center(String t, {bool bold = false, double size = _fs}) =>
      pw.Center(
        child: pw.Text(
          t,
          style: _s(bold: bold, size: size),
          textAlign: pw.TextAlign.center,
        ),
      );

  static Future<void> _print(pw.Document doc, String name) async {
    await PrinterSettings.printPdf(
      PrinterRole.pos,
      name: name,
      format: _format,
      build: () async => Uint8List.fromList(await doc.save()),
    );
  }

  // ---------------------------------------------------------------------

  /// Struk penjualan. [rows] adalah hasil join transaksi+detail+produk+user
  /// (get_trx_by_code), [reprint] menambah label "PRINT ULANG".
  static Future<void> printInvoice(
    List<Map<String, dynamic>> rows, {
    bool reprint = false,
  }) async {
    if (rows.isEmpty) return;
    final head = rows.first;
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: _format,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _center('Roxy Cell', bold: true, size: 10),
            _center('Jl. Gajahmada No.51'),
            _center('0896 2397 7700'),
            pw.SizedBox(height: 3),
            _center('INVOICE #${asStr(head['transaction_inv'])}'),
            _center('Tgl: ${dateDMY(head['transaction_date'])}'),
            if (reprint)
              pw.Center(
                child: pw.Container(
                  margin: const pw.EdgeInsets.only(top: 2),
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: pw.BoxDecoration(border: pw.Border.all(width: 1)),
                  child: pw.Text('** PRINT ULANG **', style: _s(bold: true)),
                ),
              ),
            _line(),
            pw.Row(
              children: [
                pw.Expanded(
                  flex: 50,
                  child: pw.Text('Item', style: _s(bold: true)),
                ),
                pw.Expanded(
                  flex: 10,
                  child: pw.Text('Qty', style: _s(bold: true)),
                ),
                pw.Expanded(
                  flex: 40,
                  child: pw.Text(
                    'Harga',
                    style: _s(bold: true),
                    textAlign: pw.TextAlign.left,
                  ),
                ),
              ],
            ),
            _line(),
            for (final r in rows)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 1),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      flex: 50,
                      child: pw.Text(asStr(r['product_name']), style: _s()),
                    ),
                    pw.Expanded(
                      flex: 10,
                      child: pw.Text(
                        asStr(r['transaction_detail_qty']),
                        style: _s(),
                      ),
                    ),
                    pw.Expanded(
                      flex: 40,
                      child: pw.Text(
                        rpPhp(
                          asInt(r['transaction_detail_price']) *
                              asInt(r['transaction_detail_qty']),
                        ),
                        style: _s(),
                      ),
                    ),
                  ],
                ),
              ),
            _line(),
            pw.Row(
              children: [
                pw.Expanded(
                  flex: 60,
                  child: pw.Text(
                    'SubTotal:',
                    textAlign: pw.TextAlign.right,
                    style: _s(),
                  ),
                ),
                pw.Expanded(
                  flex: 40,
                  child: pw.Text(
                    rpPhp(head['transaction_sub_total']),
                    style: _s(),
                  ),
                ),
              ],
            ),
            if (asInt(head['transaction_promo']) > 0)
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 60,
                    child: pw.Text(
                      'Diskon:',
                      textAlign: pw.TextAlign.right,
                      style: _s(),
                    ),
                  ),
                  pw.Expanded(
                    flex: 40,
                    child: pw.Text(
                      '-${rpPhp(head['transaction_promo'])}',
                      style: _s(),
                    ),
                  ),
                ],
              ),
            _line(),
            pw.Row(
              children: [
                pw.Expanded(
                  flex: 60,
                  child: pw.Text(
                    'Total:',
                    textAlign: pw.TextAlign.right,
                    style: _s(bold: true),
                  ),
                ),
                pw.Expanded(
                  flex: 40,
                  child: pw.Text(
                    rpPhp(head['transaction_total']),
                    style: _s(bold: true),
                  ),
                ),
              ],
            ),
            _line(),
            pw.SizedBox(height: 4),
            pw.Text('Kasir : ${asStr(head['user_name'])}', style: _s()),
            if (asStr(head['transaction_table']) != '0' &&
                asStr(head['transaction_table']).isNotEmpty)
              pw.Text(
                'Meja : ${asStr(head['transaction_table'])}',
                style: _s(),
              ),
          ],
        ),
      ),
    );
    await _print(doc, 'Invoice ${asStr(head['transaction_inv'])}');
  }

  // ---------------------------------------------------------------------

  static List<pw.Widget> _footer(String userName) {
    final now = DateTime.now();
    pw.Widget row(String l, String v) => pw.Row(
      children: [
        pw.Expanded(flex: 35, child: pw.Text(l, style: _s(bold: true))),
        pw.Expanded(flex: 65, child: pw.Text(':$v', style: _s(bold: true))),
      ],
    );
    return [
      _line(),
      row('Dicetak Oleh', userName),
      row('Tgl Cetak', DateFormat('dd-MMM-yyyy', 'en_US').format(now)),
      row('Jam Cetak', DateFormat('HH:mm:ss').format(now)),
    ];
  }

  static String _period(String start, String end) {
    String f(String v) {
      final d = parseDate(v);
      return d == null ? v : DateFormat('dd-MM-yyyy').format(d);
    }

    return 'Tgl: ${f(start)} Sampai ${f(end)}';
  }

  /// Printreport/print: total transaksi & jumlah nota kasir.
  static Future<void> printCashierSummary({
    required String start,
    required String end,
    required String userName,
    required Map<String, dynamic> summary,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: _format,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _center('Transaksi'),
            _center(_period(start, end)),
            _line(),
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text('Total Transaksi', style: _s(bold: true)),
                ),
                pw.Expanded(
                  child: pw.Text(
                    rpPhp(summary['transaction_total']),
                    style: _s(bold: true),
                  ),
                ),
              ],
            ),
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text('Total Nota', style: _s(bold: true)),
                ),
                pw.Expanded(
                  child: pw.Text(
                    '${asInt(summary['transaction_total_bill'])} Nota',
                    style: _s(bold: true),
                  ),
                ),
              ],
            ),
            ..._footer(userName),
          ],
        ),
      ),
    );
    await _print(doc, 'Laporan Kasir');
  }

  /// Printreport/print_trx: rincian produk terjual + total.
  static Future<void> printCashierItems({
    required String start,
    required String end,
    required String userName,
    required Map<String, dynamic> summary,
    required List<Map<String, dynamic>> items,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: _format,
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _center('Transaksi'),
            _center(_period(start, end)),
            _line(),
            for (final r in items)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 1),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '${asStr(r['product_name'])} / ${asInt(r['transaction_detail_qty'])}',
                        style: _s(bold: true),
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Text(
                        rpPhp(r['transaction_detail_total']),
                        style: _s(bold: true),
                      ),
                    ),
                  ],
                ),
              ),
            _line(),
            pw.Row(
              children: [
                pw.Expanded(
                  child: pw.Text('Total Transaksi', style: _s(bold: true)),
                ),
                pw.Expanded(
                  child: pw.Text(
                    rpPhp(summary['transaction_total']),
                    style: _s(bold: true),
                  ),
                ),
              ],
            ),
            ..._footer(userName),
          ],
        ),
      ),
    );
    await _print(doc, 'Laporan Transaksi Kasir');
  }
}
