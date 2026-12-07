import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../services/master_service.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';
import 'sales_report_screen.dart';

enum _Kind { sales, salesProduct, purchase, stock, movement }

/// Laporan Excel: setiap laporan memanggil endpoint Report/*_excell yang sama
/// dengan versi web, lalu menyimpan & membuka file xlsx hasilnya.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _hari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    "Jum'at",
    'Sabtu',
    'Minggu',
  ];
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

  // Ringkasan hari ini dari Api/dashboard (null = belum ada / tidak diizinkan).
  String? _sales, _bills, _items;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    try {
      final data = await ReportService().dashboard();
      final today =
          (data['today'] is List && (data['today'] as List).isNotEmpty)
          ? Map<String, dynamic>.from((data['today'] as List).first as Map)
          : <String, dynamic>{};
      final products =
          (data['products'] as List?)?.whereType<Map>().toList() ?? [];
      final qty = products.fold<int>(0, (a, p) => a + asInt(p['total_qty']));
      if (!mounted) return;
      setState(() {
        _sales = rupiah(asInt(today['total_transaction']));
        _bills = '${asInt(today['total_bill'])} Nota';
        _items = '$qty Item';
      });
    } catch (_) {
      // Role tanpa akses dashboard: ringkasan ditampilkan "-".
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date =
        '${_hari[now.weekday - 1]}, ${now.day} ${_bulan[now.month - 1]} ${now.year}';
    const cards = [
      _ReportCard(
        icon: Icons.bar_chart_rounded,
        title: 'Laporan Penjualan',
        desc: 'Rekap data penjualan berdasarkan periode, kasir, atau produk.',
        kind: _Kind.sales,
        tile: Color(0xFFDCEEFF),
        accent: Color(0xFF1E88FF),
      ),
      _ReportCard(
        icon: Icons.sell,
        title: 'Laporan Penjualan Product',
        desc: 'Detail penjualan per produk, jumlah dan nominal.',
        kind: _Kind.salesProduct,
        tile: Color(0xFFEAE3FB),
        accent: Color(0xFF7B5CE6),
      ),
      _ReportCard(
        icon: Icons.shopping_cart,
        title: 'Laporan Pembelian',
        desc: 'Rekap transaksi pembelian barang dari supplier.',
        kind: _Kind.purchase,
        tile: Color(0xFFDDF7EA),
        accent: Color(0xFF22B573),
      ),
      _ReportCard(
        icon: Icons.view_in_ar,
        title: 'Laporan Stock',
        desc: 'Informasi stok barang, stok akhir, masuk dan keluar.',
        kind: _Kind.stock,
        tile: Color(0xFFFFF0D2),
        accent: Color(0xFFF5A623),
      ),
      _ReportCard(
        icon: Icons.view_week,
        title: 'Laporan Kartu Stock',
        desc: 'Riwayat pergerakan stok per produk (masuk, keluar, dan saldo).',
        kind: _Kind.movement,
        tile: Color(0xFFFFE3F0),
        accent: Color(0xFFE91E8C),
      ),
    ];

    return Stack(
      children: [
        const Positioned(
          top: 6,
          right: 40,
          child: Opacity(
            opacity: .9,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: 96,
                  color: Color(0xFF6FA8F5),
                ),
                Icon(Icons.check_circle, size: 34, color: Color(0xFF2FB4FF)),
              ],
            ),
          ),
        ),
        PageFrame(
          title: 'Laporan',
          icon: Icons.description_outlined,
          subtitle: 'Pilih jenis laporan yang ingin ditampilkan, dicetak atau diunduh',
          child: ListView(
            children: [
              _SummaryBanner(
                date: date,
                sales: _sales,
                bills: _bills,
                items: _items,
              ),
              const SizedBox(height: 24),
              const Row(
                children: [
                  Icon(Icons.bar_chart, color: Brand.blue, size: 28),
                  SizedBox(width: 10),
                  Text(
                    'Daftar Laporan',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0B1F4D),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth >= 1000
                      ? 3
                      : (c.maxWidth >= 680 ? 2 : 1);
                  return GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 18,
                    childAspectRatio:
                        (c.maxWidth - (cols - 1) * 18) / cols / 152,
                    children: cards,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Banner biru "Ringkasan Hari Ini".
class _SummaryBanner extends StatelessWidget {
  final String date;
  final String? sales, bills, items;
  const _SummaryBanner({
    required this.date,
    this.sales,
    this.bills,
    this.items,
  });

  @override
  Widget build(BuildContext context) {
    Widget divider() => Container(width: 1, height: 64, color: Colors.white30);
    Widget stat(IconData icon, Color tile, String label, String? value) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: tile,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
            Text(
              value ?? '-',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF0A3FA8), Color(0xFF0E5BD8), Color(0xFF0A44BE)],
        ),
        boxShadow: Brand.softShadow(.30),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 16,
        spacing: 24,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: Colors.white,
                size: 54,
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ringkasan Hari Ini',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    date,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                ],
              ),
            ],
          ),
          divider(),
          stat(
            Icons.shopping_basket,
            const Color(0xFF14B8C8),
            'Total Penjualan',
            sales,
          ),
          divider(),
          stat(
            Icons.receipt_long,
            const Color(0xFF1E6BFF),
            'Jumlah Transaksi',
            bills,
          ),
          divider(),
          stat(Icons.layers, const Color(0xFF6C5CE7), 'Total Item', items),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;
  final _Kind kind;
  final Color tile;
  final Color accent;
  const _ReportCard({
    required this.icon,
    required this.title,
    required this.desc,
    required this.kind,
    required this.tile,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE3ECFA)),
          boxShadow: Brand.softShadow(.10),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => kind == _Kind.sales
                  ? const SalesReportScreen()
                  : _ReportForm(title: title, kind: kind),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(
              children: [
                Positioned.fill(child: CustomPaint(painter: _CardWave(accent))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          color: tile,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Icon(icon, size: 44, color: accent),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: Color(0xFF0B1F4D),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              desc,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: Color(0xFF1B2B4F),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        width: 40,
                        height: 40,
                        margin: const EdgeInsets.only(top: 22),
                        decoration: const BoxDecoration(
                          color: Color(0xFFEFF4FD),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.chevron_right,
                          color: Color(0xFF0B1F4D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lengkung tipis berwarna di dasar kartu.
class _CardWave extends CustomPainter {
  final Color color;
  const _CardWave(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * .2, h)
        ..cubicTo(w * .4, h * .86, w * .65, h * .98, w, h * .84)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = color.withValues(alpha: .16),
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * .45, h)
        ..cubicTo(w * .65, h * .93, w * .85, h * .97, w, h * .9)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = color.withValues(alpha: .18),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _ReportForm extends StatefulWidget {
  final String title;
  final _Kind kind;
  const _ReportForm({required this.title, required this.kind});

  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  final _svc = ReportService();
  DateTime _start = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _end = DateTime.now();
  bool _busy = false;

  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _products = [];
  String? _waiter; // null = semua
  String? _productId;

  bool get _needsDate =>
      widget.kind == _Kind.sales ||
      widget.kind == _Kind.salesProduct ||
      widget.kind == _Kind.purchase;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLookups());
  }

  Future<void> _loadLookups() async {
    final m = MasterService();
    if (widget.kind == _Kind.sales) {
      final u = await guarded(context, m.users);
      if (mounted && u != null) setState(() => _users = u);
    } else if (widget.kind == _Kind.movement) {
      final p = await guarded(context, m.products);
      if (mounted && p != null) {
        setState(
          () => _products = p
              .where((e) => asStr(e['reduce_stock']) == 'Y')
              .toList(),
        );
      }
    }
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

  Future<void> _export() async {
    final s = ymd(_start);
    final e = ymd(_end);
    final today = ymd(DateTime.now());
    late String path;
    late Map<String, dynamic> query;
    late String file;

    switch (widget.kind) {
      case _Kind.sales:
        path = 'Report/sales_excell';
        query = {
          'start_date': s,
          'end_date': e,
          if (_waiter != null) 'waiters': _waiter,
        };
        file = 'Laporan_Penjualan_$today.xlsx';
      case _Kind.salesProduct:
        path = 'Report/sales_product_excell';
        query = {'start_date': s, 'end_date': e};
        file = 'Laporan_Penjualan_Product_$today.xlsx';
      case _Kind.purchase:
        path = 'Report/purchase_excell';
        query = {'start_date': s, 'end_date': e};
        file = 'Laporan_Pembelian_$today.xlsx';
      case _Kind.stock:
        path = 'Report/Stock_excell';
        query = {};
        file = 'Laporan_Stock_$today.xlsx';
      case _Kind.movement:
        if (_productId == null) {
          await showError(context, 'Silahkan Pilih Produk');
          return;
        }
        path = 'Report/movementstock_excell';
        query = {'product_id': _productId};
        file = 'Laporan_Kartu_Stock_$today.xlsx';
    }

    setState(() => _busy = true);
    final saved = await guarded(
      context,
      () => _svc.downloadExcel(path, query, file),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved != null) showToast(context, 'Tersimpan: $saved');
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: widget.title,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 480,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_needsDate) ...[
                    _DateTile(
                      label: 'Tanggal Awal',
                      value: _start,
                      onTap: () => _pick(true),
                    ),
                    const SizedBox(height: 12),
                    _DateTile(
                      label: 'Tanggal Akhir',
                      value: _end,
                      onTap: () => _pick(false),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (widget.kind == _Kind.sales) ...[
                    DropdownButtonFormField<String?>(
                      initialValue: _waiter,
                      decoration: const InputDecoration(labelText: 'Waiters'),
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
                    const SizedBox(height: 12),
                  ],
                  if (widget.kind == _Kind.movement) ...[
                    DropdownButtonFormField<String>(
                      initialValue: _productId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Produk'),
                      items: [
                        for (final p in _products)
                          DropdownMenuItem(
                            value: asStr(p['product_id']),
                            child: Text(asStr(p['product_name'])),
                          ),
                      ],
                      onChanged: (v) => setState(() => _productId = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (widget.kind == _Kind.stock)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Laporan stok seluruh produk yang memotong stok.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: _busy ? null : _export,
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download),
                    label: const Text('Export Excel'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final DateTime value;
  final VoidCallback onTap;
  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today, size: 18),
        ),
        child: Text(ymd(value)),
      ),
    );
  }
}
