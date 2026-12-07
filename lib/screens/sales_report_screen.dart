import 'package:flutter/material.dart';

import '../core/sales_report_pdf.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../services/master_service.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';

/// Laporan Penjualan: filter periode & kasir, ringkasan, tabel detail per transaksi,
/// serta Export Excel (Report/sales_excell) dan Export PDF.
class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  static const _navy = Color(0xFF0B1F4D);
  static const _line = Color(0xFFC9DCF7);
  static const _perPage = 10;

  final _svc = ReportService();
  late DateTime _start;
  late DateTime _end;
  String? _waiter; // null = semua
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  bool _exporting = false;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _defaults();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final u = await guarded(context, MasterService().users);
      if (mounted && u != null) setState(() => _users = u);
      _load();
    });
  }

  void _defaults() {
    final now = DateTime.now();
    _start = DateTime(now.year, now.month, 1);
    _end = now;
    _waiter = null;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await guarded(
      context,
      () => _svc.salesReport(ymd(_start), ymd(_end), waiters: _waiter),
    );
    if (!mounted) return;
    setState(() {
      _rows = rows ?? [];
      _page = 0;
      _loading = false;
    });
  }

  Future<void> _pick(bool isStart) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => isStart ? _start = d : _end = d);
  }

  String get _cashierName {
    if (_waiter == null) return 'Semua';
    for (final u in _users) {
      if (asStr(u['user_id']) == _waiter) return asStr(u['user_name']);
    }
    return _waiter!;
  }

  Future<void> _exportExcel() async {
    setState(() => _exporting = true);
    final saved = await guarded(
      context,
      () => _svc.downloadExcel('Report/sales_excell', {
        'start_date': ymd(_start),
        'end_date': ymd(_end),
        if (_waiter != null) 'waiters': _waiter,
      }, 'Laporan_Penjualan_${ymd(DateTime.now())}.xlsx'),
    );
    if (!mounted) return;
    setState(() => _exporting = false);
    if (saved != null) showToast(context, 'Tersimpan: $saved');
  }

  Future<void> _exportPdf() async {
    setState(() => _exporting = true);
    final saved = await guarded(context, () async {
      final bytes = await buildSalesReportPdf(
        start: ymd(_start),
        end: ymd(_end),
        cashier: _cashierName,
        rows: _rows,
      );
      return _svc.saveAndOpen(
        bytes,
        'Laporan_Penjualan_${ymd(DateTime.now())}.pdf',
      );
    });
    if (!mounted) return;
    setState(() => _exporting = false);
    if (saved != null) showToast(context, 'Tersimpan: $saved');
  }

  // ---- Bagian UI ------------------------------------------------------

  Widget _card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(20),
  }) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .93),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Brand.softBorder),
      boxShadow: Brand.softShadow(.10),
    ),
    child: child,
  );

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6, left: 2),
    child: Text(
      t,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        color: _navy,
        fontSize: 13,
      ),
    ),
  );

  Widget _box({
    required Widget child,
    double width = 260,
    VoidCallback? onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      width: width,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
        boxShadow: Brand.softShadow(.06),
      ),
      child: child,
    ),
  );

  Widget _dateField(String label, DateTime value, bool isStart) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      _label(label),
      _box(
        onTap: () => _pick(isStart),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, size: 18, color: _navy),
            const SizedBox(width: 10),
            Expanded(
              child: Text(ymd(value), style: const TextStyle(fontSize: 15)),
            ),
            const Icon(Icons.calendar_month_outlined, size: 20, color: _navy),
          ],
        ),
      ),
    ],
  );

  Widget _filters() => _card(
    child: Wrap(
      spacing: 22,
      runSpacing: 14,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        _dateField('Tanggal Awal', _start, true),
        _dateField('Tanggal Akhir', _end, false),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _label('Kasir'),
            _box(
              width: 280,
              child: Row(
                children: [
                  const Icon(Icons.person_outline, size: 20, color: _navy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String?>(
                        value: _waiter,
                        isExpanded: true,
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Semua'),
                          ),
                          for (final u in _users)
                            DropdownMenuItem<String?>(
                              value: asStr(u['user_id']),
                              child: Text(asStr(u['user_name'])),
                            ),
                        ],
                        onChanged: (v) => setState(() => _waiter = v),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        HeaderButton(
          icon: Icons.search,
          label: 'Tampilkan',
          onPressed: _loading ? null : _load,
        ),
        HeaderButton(
          icon: Icons.refresh,
          label: 'Reset',
          primary: false,
          onPressed: () {
            setState(_defaults);
            _load();
          },
        ),
      ],
    ),
  );

  Widget _summary(int total, int count, int items, int avg) {
    Widget tile(IconData icon, Color color, String label, String value) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF3F8FF), Color(0xFFE8F1FF)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: .35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(icon, color: Colors.white, size: 32),
                ),
                const SizedBox(width: 16),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _navy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: _navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    return _card(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          tile(
            Icons.shopping_cart,
            const Color(0xFF1E6BFF),
            'Total Penjualan',
            rupiah(total),
          ),
          const SizedBox(width: 14),
          tile(
            Icons.receipt_long,
            const Color(0xFF2DD4A7),
            'Jumlah Transaksi',
            '$count Transaksi',
          ),
          const SizedBox(width: 14),
          tile(
            Icons.view_in_ar,
            const Color(0xFF8B6CF0),
            'Total Item',
            '$items Item',
          ),
          const SizedBox(width: 14),
          tile(
            Icons.sell,
            const Color(0xFFFFC043),
            'Rata-rata / Transaksi',
            rupiah(avg),
          ),
        ],
      ),
    );
  }

  Widget _exportBtn(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) => OutlinedButton.icon(
    onPressed: _exporting || _rows.isEmpty ? null : onTap,
    icon: Icon(icon, size: 20),
    label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    style: OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color, width: 1.4),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
    ),
  );

  Widget _cell(
    Widget child,
    int flex, {
    Alignment align = Alignment.centerLeft,
  }) => Expanded(
    flex: flex,
    child: Align(alignment: align, child: child),
  );

  Widget _tableRow(List<Widget> cells, {Color? bg, double height = 40}) =>
      Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        color: bg,
        child: Row(children: cells),
      );

  Widget _detail() {
    final pages = (_rows.length / _perPage).ceil().clamp(1, 1 << 30);
    final page = _page.clamp(0, pages - 1);
    final from = page * _perPage;
    final to = (from + _perPage).clamp(0, _rows.length);
    const head = TextStyle(
      fontWeight: FontWeight.w800,
      color: _navy,
      fontSize: 14,
    );
    const body = TextStyle(fontSize: 14);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.format_list_bulleted,
                color: Brand.blue,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Text(
                'Detail Penjualan',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
              const Spacer(),
              _exportBtn(
                Icons.table_chart_outlined,
                'Export Excel',
                const Color(0xFF16A05A),
                _exportExcel,
              ),
              const SizedBox(width: 12),
              _exportBtn(
                Icons.picture_as_pdf_outlined,
                'Export PDF',
                const Color(0xFFE53935),
                _exportPdf,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                _tableRow(
                  [
                    _cell(const Text('No', style: head), 1),
                    _cell(const Text('Tanggal & Waktu', style: head), 3),
                    _cell(const Text('No. Transaksi', style: head), 3),
                    _cell(const Text('Kasir', style: head), 2),
                    _cell(
                      const Text('Jumlah Item', style: head),
                      2,
                      align: Alignment.center,
                    ),
                    _cell(
                      const Text('Total Penjualan', style: head),
                      3,
                      align: Alignment.centerRight,
                    ),
                  ],
                  bg: const Color(0xFFEAF2FF),
                  height: 44,
                ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Text(
                        'Tidak ada transaksi pada periode ini',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  )
                else
                  for (var i = from; i < to; i++)
                    _tableRow([
                      _cell(Text('${i + 1}', style: body), 1),
                      _cell(
                        Text(asStr(_rows[i]['created_at']), style: body),
                        3,
                      ),
                      _cell(
                        Text(asStr(_rows[i]['transaction_inv']), style: body),
                        3,
                      ),
                      _cell(Text(asStr(_rows[i]['user_name']), style: body), 2),
                      _cell(
                        Text(asStr(_rows[i]['total_qty']), style: body),
                        2,
                        align: Alignment.center,
                      ),
                      _cell(
                        Text(
                          rupiah(asInt(_rows[i]['transaction_total'])),
                          style: body,
                        ),
                        3,
                        align: Alignment.centerRight,
                      ),
                    ], bg: i.isEven ? Colors.white : const Color(0xFFF6F9FF)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.info, size: 22, color: Color(0xFF7FA3DC)),
              const SizedBox(width: 10),
              Text(
                _rows.isEmpty
                    ? 'Menampilkan 0 dari 0 transaksi'
                    : 'Menampilkan ${from + 1} – $to dari ${_rows.length} transaksi',
                style: const TextStyle(fontSize: 14),
              ),
              const Spacer(),
              Pager(
                page: page,
                pages: pages,
                onPage: (p) => setState(() => _page = p),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _rows.fold<int>(
      0,
      (a, r) => a + asInt(r['transaction_total']),
    );
    final items = _rows.fold<int>(0, (a, r) => a + asInt(r['total_qty']));
    final avg = _rows.isEmpty ? 0 : total ~/ _rows.length;

    return SubPage(
      title: 'Laporan Penjualan',
      icon: Icons.grid_view_rounded,
      subtitle: 'Rekap data penjualan berdasarkan periode tanggal.',
      child: ListView(
        children: [
          _filters(),
          const SizedBox(height: 14),
          _summary(total, _rows.length, items, avg),
          const SizedBox(height: 14),
          _detail(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
