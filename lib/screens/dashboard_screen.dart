import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';
import 'master_screens.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _svc = ReportService();
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await guarded(context, _svc.dashboard);
    if (!mounted) return;
    setState(() {
      _data = data ?? _data;
      _loading = false;
    });
  }

  Map<String, dynamic> _first(String key) {
    final list = _data?[key];
    if (list is List && list.isNotEmpty && list.first is Map) {
      return Map<String, dynamic>.from(list.first as Map);
    }
    return {};
  }

  @override
  Widget build(BuildContext context) {
    final today = _first('today');
    final month = _first('month');
    final products =
        (_data?['products'] as List?)?.whereType<Map>().toList() ?? [];
    final itemCount = products.fold<int>(
      0,
      (a, p) => a + asInt(p['total_qty']),
    );

    return PageFrame(
      title: 'Dashboard',
      actions: [
        FilledButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.sync),
          label: const Text('Reload'),
          style: FilledButton.styleFrom(
            backgroundColor: Brand.blue,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          ),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        Icons.calendar_month_outlined,
                        'Transaksi Hari Ini',
                        '${asInt(today['total_bill'])} Nota',
                        today['total_transaction'],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: _StatCard(
                        Icons.calendar_view_month_outlined,
                        'Transaksi Bulan Ini',
                        '${asInt(month['total_bill'])} Nota',
                        month['total_transaction'],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const _SectionTitle(Icons.layers_outlined, 'Master Data'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    for (final m in MasterKind.values)
                      _MasterChip(
                        icon: m.icon,
                        label: m.title,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MasterListScreen(kind: m),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 260,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Expanded(flex: 3, child: _SalesChartCard()),
                      const SizedBox(width: 18),
                      Expanded(
                        flex: 2,
                        child: GlassCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const IconTile(
                                    Icons.shopping_bag_outlined,
                                    size: 66,
                                  ),
                                  const SizedBox(width: 16),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Total Penjualan Hari Ini',
                                        style: TextStyle(
                                          color: AppColors.text,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        rpPhp(today['total_transaction']),
                                        style: const TextStyle(
                                          color: Brand.blue,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const Spacer(),
                              const Divider(color: Color(0xFFE3ECFA)),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: _MiniStat(
                                      Icons.receipt_long_outlined,
                                      'Jumlah Nota',
                                      '${asInt(today['total_bill'])}',
                                      const Color(0xFF22B573),
                                      const Color(0xFFDDF7EA),
                                    ),
                                  ),
                                  Expanded(
                                    child: _MiniStat(
                                      Icons.inventory_2_outlined,
                                      'Jumlah Item',
                                      '$itemCount',
                                      const Color(0xFF7B5CE6),
                                      const Color(0xFFEBE4FF),
                                    ),
                                  ),
                                ],
                              ),
                              const Spacer(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _SectionTitle(
                        Icons.sell_outlined,
                        'Penjualan Produk Hari Ini',
                      ),
                      const SizedBox(height: 12),
                      if (products.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 70,
                                  color: Color(0xFF5B9BFF),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Belum ada penjualan',
                                  style: TextStyle(
                                    fontSize: 17,
                                    color: AppColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('Produk')),
                              DataColumn(label: Text('Qty'), numeric: true),
                              DataColumn(label: Text('Total'), numeric: true),
                            ],
                            rows: [
                              for (final p in products)
                                DataRow(
                                  cells: [
                                    DataCell(Text(asStr(p['product_name']))),
                                    DataCell(Text(asStr(p['total_qty']))),
                                    DataCell(Text(rpPhp(p['total_harga']))),
                                  ],
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String text;
  const _SectionTitle(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: Brand.blue, size: 26),
      const SizedBox(width: 10),
      Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 18,
          color: Color(0xFF0B1F4D),
        ),
      ),
    ],
  );
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String bills;
  final dynamic total;
  const _StatCard(this.icon, this.title, this.bills, this.total);

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          IconTile(icon, size: 82),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: AppColors.text, fontSize: 15),
              ),
              Text(
                bills,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0B1F4D),
                ),
              ),
              Text(
                rpPhp(total),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF14C45A),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MasterChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MasterChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFC9DCF7)),
          boxShadow: Brand.softShadow(.12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22, color: const Color(0xFF0B1F4D)),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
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

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final Color background;
  const _MiniStat(
    this.icon,
    this.label,
    this.value,
    this.color,
    this.background,
  );

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconTile(icon, size: 48, color: color, background: background),
      const SizedBox(width: 12),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.text),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0B1F4D),
            ),
          ),
        ],
      ),
    ],
  );
}

/// Kerangka grafik penjualan per jam. API dashboard belum menyediakan data per jam,
/// jadi [values] masih kosong (semua 0); isi 13 nilai (08:00–20:00) bila datanya tersedia.
class _SalesChartCard extends StatelessWidget {
  const _SalesChartCard();

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      wave: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SectionTitle(Icons.bar_chart, 'Statistik Penjualan'),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFC9DCF7)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: 'Hari Ini',
                    isDense: true,
                    items: const [
                      DropdownMenuItem(
                        value: 'Hari Ini',
                        child: Text('Hari Ini'),
                      ),
                    ],
                    onChanged: (_) {},
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _ChartPainter(values: []),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> values;
  const _ChartPainter({required this.values});

  @override
  void paint(Canvas canvas, Size s) {
    const left = 34.0, bottom = 24.0;
    final maxV = values.isEmpty
        ? 10.0
        : (values
              .reduce((a, b) => a > b ? a : b)
              .ceilToDouble()
              .clamp(10, 1e9));
    final plotH = s.height - bottom;
    final grid = Paint()..color = const Color(0xFFE3ECFA);
    const style = TextStyle(color: AppColors.text, fontSize: 12);

    void label(String t, Offset at, {bool center = false}) {
      final tp = TextPainter(
        text: TextSpan(text: t, style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        center
            ? at - Offset(tp.width / 2, 0)
            : at - Offset(tp.width, tp.height / 2),
      );
    }

    for (var i = 0; i <= 5; i++) {
      final y = plotH - plotH * i / 5;
      canvas.drawLine(Offset(left, y), Offset(s.width, y), grid);
      label('${(maxV * i / 5).round()}', Offset(left - 8, y));
    }
    final slot = (s.width - left) / 13;
    for (var i = 0; i < 13; i++) {
      final x = left + slot * i + slot / 2;
      label(
        '${(8 + i).toString().padLeft(2, '0')}:00',
        Offset(x, plotH + 6),
        center: true,
      );
      if (i < values.length && values[i] > 0) {
        final bh = plotH * values[i] / maxV;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 12, plotH - bh, 24, bh),
            const Radius.circular(6),
          ),
          Paint()..color = Brand.blue,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => old.values != values;
}
