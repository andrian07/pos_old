import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/receipt_printer.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../services/report_service.dart';
import '../state/auth_state.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';

enum _Format { pdf, excel }

/// Printreport: cetak laporan penjualan kasir yang sedang login, sebagai
/// struk/PDF (dialog cetak Windows) atau Excel (Report/sales_excell).
class PrintReportScreen extends StatefulWidget {
  const PrintReportScreen({super.key});

  @override
  State<PrintReportScreen> createState() => _PrintReportScreenState();
}

class _PrintReportScreenState extends State<PrintReportScreen> {
  static const _navy = Color(0xFF0B1F4D);
  static const _bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final _svc = ReportService();
  late DateTime _start;
  late DateTime _end;
  _Format _format = _Format.pdf;
  bool _withDetail = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, 1);
    _end = now;
  }

  String _long(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_bulan[d.month - 1]} ${d.year}';

  Future<void> _pick(bool isStart) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => isStart ? _start = d : _end = d);
  }

  /// Cetak (PDF) atau unduh (Excel) sesuai format terpilih.
  Future<void> _print() async {
    final user = context.read<AuthState>().user!;
    final s = ymd(_start);
    final e = ymd(_end);
    setState(() => _busy = true);
    await guarded(context, () async {
      if (_format == _Format.excel) {
        final saved = await _svc.downloadExcel('Report/sales_excell', {
          'start_date': s,
          'end_date': e,
          'waiters': user.id.toString(),
        }, 'Laporan_Penjualan_${ymd(DateTime.now())}.xlsx');
        if (mounted) showToast(context, 'Tersimpan: $saved');
        return;
      }
      final data = await _svc.printReport(s, e);
      await ReceiptPrinter.printCashierSummary(
        start: s,
        end: e,
        userName: user.name,
        summary: data.summary,
      );
      if (_withDetail) {
        await ReceiptPrinter.printCashierItems(
          start: s,
          end: e,
          userName: user.name,
          summary: data.summary,
          items: data.items,
        );
      }
    });
    if (mounted) setState(() => _busy = false);
  }

  /// Pratinjau isi laporan di layar sebelum dicetak.
  Future<void> _preview() async {
    final user = context.read<AuthState>().user!;
    setState(() => _busy = true);
    final data = await guarded(
      context,
      () => _svc.printReport(ymd(_start), ymd(_end)),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (data == null) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Preview Laporan Penjualan'),
        content: SizedBox(
          width: 520,
          height: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Periode ${_long(_start)} – ${_long(_end)}   |   Kasir: ${user.name}',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _previewStat(
                    'Total Transaksi',
                    rpPhp(data.summary['transaction_total']),
                  ),
                  const SizedBox(width: 12),
                  _previewStat(
                    'Jumlah Nota',
                    '${asInt(data.summary['transaction_total_bill'])}',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Rincian Produk',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: data.items.isEmpty
                    ? const Center(
                        child: Text(
                          'Tidak ada transaksi',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      )
                    : ListView(
                        children: [
                          for (final it in data.items)
                            ListTile(
                              dense: true,
                              title: Text(asStr(it['product_name'])),
                              subtitle: Text('Qty ${asStr(it['total_qty'])}'),
                              trailing: Text(
                                rpPhp(it['total_harga']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Widget _previewStat(String label, String value) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: Brand.navy,
            ),
          ),
        ],
      ),
    ),
  );

  // ---- UI -------------------------------------------------------------

  Widget _card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(24),
  }) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .94),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Brand.softBorder),
      boxShadow: Brand.softShadow(.10),
    ),
    child: child,
  );

  Widget _title(IconData icon, String text) => Row(
    children: [
      Icon(icon, color: Brand.blue, size: 28),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: _navy,
          ),
        ),
      ),
    ],
  );

  Widget _field({required Widget child, VoidCallback? onTap}) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD5E2F5), width: 1.3),
      ),
      child: child,
    ),
  );

  Widget _dateField(String label, DateTime v, bool isStart) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 15, color: _navy)),
        const SizedBox(height: 8),
        _field(
          onTap: () => _pick(isStart),
          child: Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 22, color: _navy),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  ymd(v),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _formatOption(_Format f, String title, String desc, Widget badge) {
    final sel = _format == f;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _format = f),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 104),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            color: sel ? const Color(0xFFF0F6FF) : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: sel ? Brand.blue : const Color(0xFFDDE6F3),
              width: sel ? 2 : 1.3,
            ),
          ),
          child: Row(
            children: [
              Icon(
                sel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: sel ? Brand.blue : const Color(0xFF9AA8C0),
                size: 30,
              ),
              const SizedBox(width: 16),
              badge,
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: _navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(desc, style: const TextStyle(fontSize: 14.5)),
                  ],
                ),
              ),
              if (sel)
                const Icon(Icons.check_circle, color: Brand.blue, size: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fileBadge(String text, Color color) => Container(
    width: 62,
    height: 70,
    alignment: Alignment.bottomCenter,
    padding: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
    ),
  );

  Widget _infoRow(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        Icon(icon, color: Brand.blue, size: 26),
        const SizedBox(width: 12),
        SizedBox(
          width: 112,
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        Expanded(
          child: Text(
            ': $value',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthState>().user!;

    return Stack(
      children: [
        const Positioned(
          top: 8,
          right: 44,
          child: Icon(Icons.print_rounded, size: 100, color: Color(0xFF7FB0F5)),
        ),
        PageFrame(
          title: 'Cetak Laporan Penjualan',
          icon: Icons.print_outlined,
          subtitle: 'Cetak laporan penjualan berdasarkan periode, kasir, dan format yang diinginkan.',
          child: ListView(
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _title(Icons.calendar_month, 'Pengaturan Laporan'),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                _dateField('Tanggal Awal', _start, true),
                                const SizedBox(width: 22),
                                _dateField('Tanggal Akhir', _end, false),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Kasir',
                              style: TextStyle(fontSize: 15, color: _navy),
                            ),
                            const SizedBox(height: 8),
                            _field(
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.person_outline,
                                    size: 24,
                                    color: _navy,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    user.name,
                                    style: const TextStyle(fontSize: 17),
                                  ),
                                  const Spacer(),
                                  const Tooltip(
                                    message: 'Laporan hanya untuk kasir yang sedang login',
                                    child: Icon(
                                      Icons.lock_outline,
                                      size: 18,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 22),
                    Expanded(
                      child: _card(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _title(Icons.description, 'Preview Informasi'),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                10,
                                18,
                                10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDF3FD),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      children: [
                                        _infoRow(
                                          Icons.shopping_cart_outlined,
                                          'Jenis Laporan',
                                          'Laporan Penjualan',
                                        ),
                                        _infoRow(
                                          Icons.calendar_month_outlined,
                                          'Periode',
                                          '${_long(_start)} – ${_long(_end)}',
                                        ),
                                        _infoRow(
                                          Icons.person_outline,
                                          'Kasir',
                                          user.name,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.trending_up,
                                    size: 84,
                                    color: Color(0xFF8DB8F2),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title(Icons.print_outlined, 'Format Cetak'),
                    const SizedBox(height: 18),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _formatOption(
                            _Format.pdf,
                            'PDF',
                            'Cocok untuk arsip, berbagi, dan dicetak.',
                            _fileBadge('PDF', const Color(0xFFE53935)),
                          ),
                          const SizedBox(width: 22),
                          _formatOption(
                            _Format.excel,
                            'Excel',
                            'Cocok untuk pengolahan dan analisis data.',
                            _fileBadge('XLSX', const Color(0xFF16A05A)),
                          ),
                        ],
                      ),
                    ),
                    if (_format == _Format.pdf) ...[
                      const SizedBox(height: 10),
                      InkWell(
                        onTap: () => setState(() => _withDetail = !_withDetail),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                value: _withDetail,
                                onChanged: (v) =>
                                    setState(() => _withDetail = v ?? false),
                              ),
                              const Text(
                                'Sertakan rincian transaksi per produk',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _card(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _preview,
                      icon: const Icon(Icons.search, size: 26),
                      label: const Text(
                        'Preview',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Brand.blue,
                        backgroundColor: Colors.white,
                        side: const BorderSide(
                          color: Color(0xFFD5E2F5),
                          width: 1.4,
                        ),
                        shape: const StadiumBorder(),
                        minimumSize: const Size(280, 66),
                      ),
                    ),
                    const SizedBox(width: 26),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: Brand.buttonGradient,
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: Brand.softShadow(.4),
                      ),
                      child: FilledButton.icon(
                        onPressed: _busy ? null : _print,
                        icon: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.print_outlined, size: 26),
                        label: const Text(
                          'Cetak Laporan',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: const StadiumBorder(),
                          minimumSize: const Size(360, 66),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}
