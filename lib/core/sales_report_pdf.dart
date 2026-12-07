import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'util.dart';

/// PDF Laporan Penjualan (A4 landscape): ringkasan + tabel detail per transaksi.
Future<Uint8List> buildSalesReportPdf({
  required String start,
  required String end,
  required String cashier,
  required List<Map<String, dynamic>> rows,
}) async {
  final total = rows.fold<int>(0, (a, r) => a + asInt(r['transaction_total']));
  final items = rows.fold<int>(0, (a, r) => a + asInt(r['total_qty']));
  final avg = rows.isEmpty ? 0 : total ~/ rows.length;
  final blue = PdfColor.fromInt(0xFF0A3FA8);

  pw.Widget stat(String label, String value) => pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(10),
      margin: const pw.EdgeInsets.only(right: 8),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFEAF2FF),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
          pw.SizedBox(height: 3),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: blue,
            ),
          ),
        ],
      ),
    ),
  );

  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      margin: const pw.EdgeInsets.all(28),
      header: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'ROXY CELL - Laporan Penjualan',
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: blue,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Periode $start s/d $end   |   Kasir: $cashier',
            style: const pw.TextStyle(fontSize: 10),
          ),
          pw.SizedBox(height: 10),
        ],
      ),
      build: (_) => [
        pw.Row(
          children: [
            stat('Total Penjualan', rupiah(total)),
            stat('Jumlah Transaksi', '${rows.length} Transaksi'),
            stat('Total Item', '$items Item'),
            stat('Rata-rata / Transaksi', rupiah(avg)),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.TableHelper.fromTextArray(
          headers: [
            'No',
            'Tanggal & Waktu',
            'No. Transaksi',
            'Kasir',
            'Jumlah Item',
            'Total Penjualan',
          ],
          data: [
            for (var i = 0; i < rows.length; i++)
              [
                '${i + 1}',
                asStr(rows[i]['created_at']),
                asStr(rows[i]['transaction_inv']),
                asStr(rows[i]['user_name']),
                asStr(rows[i]['total_qty']),
                rupiah(asInt(rows[i]['transaction_total'])),
              ],
          ],
          headerStyle: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
          ),
          headerDecoration: pw.BoxDecoration(color: blue),
          cellStyle: const pw.TextStyle(fontSize: 9),
          cellAlignments: {
            0: pw.Alignment.center,
            4: pw.Alignment.center,
            5: pw.Alignment.centerRight,
          },
          oddRowDecoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFF4F8FF),
          ),
        ),
      ],
    ),
  );
  return doc.save();
}
