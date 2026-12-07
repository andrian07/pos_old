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
  int _tab = 0;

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
    final missing = chosen != null && !_printers.any((p) => p.name == chosen);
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
                    Text(desc, style: const TextStyle(color: AppColors.muted)),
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

  Widget _menuItem(int i, IconData icon, String label) {
    final sel = _tab == i;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _tab = i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: sel ? Brand.buttonGradient : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon, color: sel ? Colors.white : const Color(0xFF0B2A6B)),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: sel ? Colors.white : const Color(0xFF0B2A6B),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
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
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _menuItem(0, Icons.print_outlined, 'Setting Printer'),
        _menuItem(1, Icons.straighten, 'Ukuran Kertas'),
      ],
    ),
  );

  Widget _content() {
    if (_tab == 1) return const _PaperTab();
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
          if (c.maxWidth < 760) {
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _menuItem(0, Icons.print_outlined, "Printer"),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _menuItem(1, Icons.straighten, "Kertas")),
                  ],
                ),
                Expanded(child: _content()),
              ],
            );
          }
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

/// Ukuran kertas struk POS dan label barcode.
class _PaperTab extends StatefulWidget {
  const _PaperTab();

  @override
  State<_PaperTab> createState() => _PaperTabState();
}

class _PaperTabState extends State<_PaperTab> {
  late double _pos = PaperSettings.posWidth;
  final _posC = TextEditingController();
  final _lw = TextEditingController();
  final _lh = TextEditingController();

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  void initState() {
    super.initState();
    _posC.text = _fmt(PaperSettings.posWidth);
    _lw.text = _fmt(PaperSettings.labelW);
    _lh.text = _fmt(PaperSettings.labelH);
  }

  @override
  void dispose() {
    _posC.dispose();
    _lw.dispose();
    _lh.dispose();
    super.dispose();
  }

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    final pos = _num(_posC);
    final lw = _num(_lw);
    final lh = _num(_lh);
    if (pos == null || pos < 30 || pos > 220) {
      await showError(context, 'Lebar struk harus 30–220 mm');
      return;
    }
    if (lw == null || lw < 15 || lw > 120 || lh == null || lh < 8 || lh > 120) {
      await showError(
        context,
        'Ukuran label tidak valid (lebar 15–120 mm, tinggi 8–120 mm)',
      );
      return;
    }
    await PaperSettings.save(pos: pos, lw: lw, lh: lh);
    if (mounted) showToast(context, 'Ukuran kertas disimpan');
  }

  Widget _box(String title, String desc, IconData icon, Widget body) =>
      Container(
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.only(bottom: 16),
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
            body,
          ],
        ),
      );

  Widget _mmField(String label, TextEditingController c, VoidCallback? onCh) =>
      Expanded(
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => onCh?.call(),
          decoration: InputDecoration(labelText: label, suffixText: 'mm'),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        _box(
          'Kertas Struk POS',
          'Lebar kertas thermal untuk struk dan ringkasan kasir.',
          Icons.receipt_long_outlined,
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final w in const [58.0, 80.0])
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text('${w.toInt()} mm'),
                    selected: _pos == w,
                    showCheckmark: false,
                    selectedColor: Brand.blue,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _pos == w ? Colors.white : const Color(0xFF0B2A6B),
                    ),
                    onSelected: (_) => setState(() {
                      _pos = w;
                      _posC.text = _fmt(w);
                    }),
                  ),
                ),
              const SizedBox(width: 10),
              SizedBox(
                width: 180,
                child: Row(
                  children: [
                    _mmField(
                      'Lebar manual',
                      _posC,
                      () => setState(() => _pos = _num(_posC) ?? 0),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _box(
          'Label Barcode',
          'Ukuran satu label. Lebar kertas = jumlah kolom × lebar label.',
          Icons.qr_code_2,
          Row(
            children: [
              _mmField('Lebar label', _lw, null),
              const SizedBox(width: 16),
              _mmField('Tinggi label', _lh, null),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Simpan'),
            style: FilledButton.styleFrom(
              backgroundColor: Brand.blue,
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 18),
            ),
          ),
        ),
      ],
    );
  }
}
