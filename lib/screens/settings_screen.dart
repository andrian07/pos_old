import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/printer_settings.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<Printer> _printers = [];
  final Map<PrinterRole, String?> _chosen = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    List<Printer> list = [];
    try {
      list = await Printing.listPrinters();
    } catch (_) {}
    for (final r in PrinterRole.values) {
      _chosen[r] = await PrinterSettings.saved(r);
    }
    if (!mounted) return;
    setState(() {
      _printers = list;
      _loading = false;
    });
  }

  Future<void> _set(PrinterRole role, String? name) async {
    await PrinterSettings.save(role, name);
    if (!mounted) return;
    setState(() => _chosen[role] = name);
    showToast(context, 'Printer disimpan');
  }

  Future<void> _test(PrinterRole role) async {
    final label = role == PrinterRole.pos ? 'POS' : 'Barcode';
    final format = role == PrinterRole.pos
        ? const PdfPageFormat(
            58 * PdfPageFormat.mm,
            80 * PdfPageFormat.mm,
            marginAll: 2 * PdfPageFormat.mm,
          )
        : PdfPageFormat.a6;
    await guarded(context, () async {
      await PrinterSettings.printPdf(
        role,
        name: 'Tes Cetak $label',
        format: format,
        build: () async {
          final doc = pw.Document();
          doc.addPage(
            pw.Page(
              pageFormat: format,
              build: (_) => pw.Center(
                child: pw.Text(
                  'TES CETAK $label\nRoxy Cell',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
            ),
          );
          return Uint8List.fromList(await doc.save());
        },
      );
      return null;
    });
  }

  Widget _card(PrinterRole role, String title, String desc, IconData icon) {
    final chosen = _chosen[role];
    final missing =
        chosen != null && !_printers.any((p) => p.name == chosen);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(22),
        boxShadow: Brand.softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Brand.blue, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0B2A6B),
                      ),
                    ),
                    Text(
                      desc,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<String?>(
            key: ValueKey('${role.name}-$chosen-${_printers.length}'),
            initialValue: missing ? null : chosen,
            isExpanded: true,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.print_outlined),
              hintText: 'Pilih printer',
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Tanya setiap kali (dialog cetak)'),
              ),
              for (final p in _printers)
                DropdownMenuItem<String?>(
                  value: p.name,
                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => _set(role, v),
          ),
          if (missing)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Printer "$chosen" tidak ditemukan. Cetak akan memakai dialog cetak.',
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => _test(role),
              icon: const Icon(Icons.print),
              label: const Text('Tes Cetak'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Brand.blue,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu() => Container(
    width: 240,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.95),
      borderRadius: BorderRadius.circular(22),
      boxShadow: Brand.softShadow(),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: Brand.buttonGradient,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(Icons.print_outlined, color: Colors.white),
          SizedBox(width: 12),
          Text(
            'Setting Printer',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _printers.isEmpty
                    ? 'Tidak ada printer terdeteksi di komputer ini.'
                    : '${_printers.length} printer terdeteksi.',
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Muat ulang daftar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _card(
          PrinterRole.pos,
          'Printer POS',
          'Dipakai untuk mencetak struk penjualan dan ringkasan kasir.',
          Icons.receipt_long_outlined,
        ),
        const SizedBox(height: 16),
        _card(
          PrinterRole.barcode,
          'Printer Barcode',
          'Dipakai untuk mencetak label barcode produk.',
          Icons.qr_code_2,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Setting',
      icon: Icons.settings_outlined,
      subtitle: 'Atur printer dan preferensi aplikasi.',
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 760) return _content();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _menu(),
              const SizedBox(width: 20),
              Expanded(child: _content()),
            ],
          );
        },
      ),
    );
  }
}
