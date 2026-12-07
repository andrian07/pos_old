import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';
import '../widgets/product_autocomplete.dart';

class PurchaseListScreen extends StatefulWidget {
  const PurchaseListScreen({super.key});

  @override
  State<PurchaseListScreen> createState() => _PurchaseListScreenState();
}

class _PurchaseListScreenState extends State<PurchaseListScreen> {
  final _svc = ReportService();
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await guarded(context, _svc.purchases);
    if (!mounted) return;
    setState(() {
      _rows = rows ?? _rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Purchase',
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PurchaseAddScreen()),
            );
            if (mounted) _load();
          },
          icon: const Icon(Icons.add),
          label: const Text('Tambah'),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : DataTableCard(
              columns: const [
                DataColumnSpec('Invoice'),
                DataColumnSpec('Total', numeric: true),
                DataColumnSpec('Tanggal'),
                DataColumnSpec('Action'),
              ],
              searchText: [
                for (final r in _rows)
                  '${r['purchase_inv']} ${r['purchase_date']}',
              ],
              rows: [
                for (final r in _rows)
                  [
                    Text(asStr(r['purchase_inv'])),
                    Text(rpPhp(r['purchase_total'])),
                    Text(dateDMY(r['purchase_date'])),
                    IconAction(
                      icon: Icons.visibility_outlined,
                      tooltip: 'Detail',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PurchaseDetailScreen(
                            inv: asStr(r['purchase_inv']),
                          ),
                        ),
                      ),
                    ),
                  ],
              ],
            ),
    );
  }
}

class PurchaseDetailScreen extends StatefulWidget {
  final String inv;
  const PurchaseDetailScreen({super.key, required this.inv});

  @override
  State<PurchaseDetailScreen> createState() => _PurchaseDetailScreenState();
}

class _PurchaseDetailScreenState extends State<PurchaseDetailScreen> {
  final _svc = ReportService();
  Map<String, dynamic> _header = {};
  List<Map<String, dynamic>> _detail = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await guarded(context, () => _svc.purchaseDetail(widget.inv));
    if (!mounted) return;
    setState(() {
      if (res != null) {
        _header = res.header;
        _detail = res.detail;
      }
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Detail Pembelian ${widget.inv}',
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 40,
                      runSpacing: 8,
                      children: [
                        _kv('Invoice', asStr(_header['purchase_inv'])),
                        _kv('Tanggal', dateDMY(_header['purchase_date'])),
                        _kv('Total', rpPhp(_header['purchase_total'])),
                        _kv('Catatan', asStr(_header['purchase_ket'])),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: SizedBox(
                    width: double.infinity,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Produk')),
                        DataColumn(label: Text('Harga'), numeric: true),
                        DataColumn(label: Text('Qty'), numeric: true),
                        DataColumn(label: Text('Total'), numeric: true),
                      ],
                      rows: [
                        for (final d in _detail)
                          DataRow(
                            cells: [
                              DataCell(Text(asStr(d['product_name']))),
                              DataCell(Text(rpPhp(d['dt_purchase_price']))),
                              DataCell(Text(asStr(d['dt_purchase_qty']))),
                              DataCell(Text(rpPhp(d['dt_purchase_subtotal']))),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _kv(String k, String v) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(k, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      Text(
        v.isEmpty ? '-' : v,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ],
  );
}

// ---------------------------------------------------------------------------

class PurchaseAddScreen extends StatefulWidget {
  const PurchaseAddScreen({super.key});

  @override
  State<PurchaseAddScreen> createState() => _PurchaseAddScreenState();
}

class _PurchaseAddScreenState extends State<PurchaseAddScreen> {
  final _svc = ReportService();
  final _product = TextEditingController();
  final _productFocus = FocusNode();
  final _qty = TextEditingController();
  final _price = TextEditingController(text: '0');
  final _remark = TextEditingController();

  StockProduct? _selected;
  List<Map<String, dynamic>> _temp = [];
  int _footer = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _product.dispose();
    _productFocus.dispose();
    _qty.dispose();
    _price.dispose();
    _remark.dispose();
    super.dispose();
  }

  int get _total => asInt(_qty.text) * asInt(_price.text);

  Future<void> _refresh() async {
    final temp = await guarded(context, _svc.tempPurchase);
    if (!mounted) return;
    final footer = await guarded(context, _svc.purchaseFooterTotal);
    if (!mounted) return;
    setState(() {
      _temp = temp ?? _temp;
      _footer = footer ?? _footer;
    });
  }

  void _clearInput() {
    _product.clear();
    _qty.clear();
    _price.text = '0';
    _selected = null;
  }

  Future<void> _add() async {
    final sel = _selected;
    if (sel == null) {
      await showError(context, 'Silahakan Pilih Produk');
      return;
    }
    if (asInt(_qty.text) <= 0) {
      await showError(context, 'Qty Harus Lebih Besar Dari 0');
      return;
    }
    final err = await guarded(
      context,
      () => _svc.addTempPurchase(
        productId: sel.id,
        productName: sel.name,
        qty: asInt(_qty.text),
        price: asInt(_price.text),
      ),
    );
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
      return;
    }
    setState(_clearInput);
    showToast(context, 'Saved!');
    _refresh();
  }

  void _edit(Map<String, dynamic> row) {
    setState(() {
      _selected = StockProduct(
        asInt(row['product_id']),
        asStr(row['product_name']),
        0,
      );
      _product.text = asStr(row['product_name']);
      _qty.text = asStr(row['qty']);
      _price.text = '${asInt(row['price'])}';
    });
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final err = await guarded(
      context,
      () => _svc.deleteTempPurchase(asInt(row['product_id'])),
    );
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
    } else {
      _refresh();
    }
  }

  Future<void> _save() async {
    if (_footer == 0) {
      await showError(context, 'Silahakan Isi Data Terlebih Dahulu!');
      return;
    }
    setState(() => _busy = true);
    final err = await guarded(
      context,
      () => _svc.savePurchase(_footer, _remark.text),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      await showError(context, err);
      return;
    }
    showToast(context, 'Saved!');
    Navigator.of(context).pop();
  }

  Future<void> _cancel() async {
    final ok = await confirmDialog(
      context,
      text: 'Apakah Anda Yakin Membatalkan Input ?',
      confirmLabel: 'Ya',
    );
    if (!ok || !mounted) return;
    await guarded(context, _svc.clearTempPurchase);
    if (mounted) Navigator.of(context).pop();
  }

  Widget _card(Widget child, {EdgeInsets? padding}) => Container(
    padding: padding ?? const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(20),
      boxShadow: Brand.softShadow(),
    ),
    child: child,
  );

  Widget _lead(IconData icon, {double size = 54}) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFFEAF2FF),
      borderRadius: BorderRadius.circular(size * 0.3),
    ),
    child: Icon(icon, color: Brand.blue, size: size * 0.52),
  );

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      t,
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 13,
        color: Color(0xFF0B2A6B),
      ),
    ),
  );

  Widget _readonly(String text) => Container(
    height: 48,
    alignment: Alignment.centerLeft,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: const Color(0xFFF1F5FB),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFDDE6F3)),
    ),
    child: Text(text, style: const TextStyle(fontSize: 15)),
  );

  void _step(int d) {
    final n = (asInt(_qty.text) + d).clamp(0, 1 << 30);
    setState(() => _qty.text = '$n');
  }

  Widget _stepBtn(IconData i, VoidCallback f) => InkWell(
    onTap: f,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Icon(i, size: 20, color: Brand.blue),
    ),
  );

  Widget _entry() {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return _card(
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _lead(Icons.qr_code_scanner),
          const SizedBox(width: 16),
          Expanded(
            flex: 5,
            child: SizedBox(
              height: 52,
              child: ProductAutocomplete(
                controller: _product,
                focusNode: _productFocus,
                hint: 'Cari produk (kode, nama, atau barcode) ...',
                onSelected: (p) => setState(() {
                  _selected = p;
                  if (asInt(_qty.text) <= 0) _qty.text = '1';
                }),
                onCleared: () => _selected = null,
              ),
            ),
          ),
          const SizedBox(width: 20),
          SizedBox(
            width: 168,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Qty'),
                SizedBox(
                  height: 48,
                  child: TextField(
                    controller: _qty,
                    inputFormatters: digits,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: '1',
                      contentPadding: EdgeInsets.zero,
                      prefixIcon: _stepBtn(Icons.remove, () => _step(-1)),
                      suffixIcon: _stepBtn(Icons.add, () => _step(1)),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Harga Beli'),
                SizedBox(
                  height: 48,
                  child: TextField(
                    controller: _price,
                    inputFormatters: digits,
                    decoration: const InputDecoration(prefixText: 'Rp  '),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_label('Total'), _readonly(rupiah(_total))],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
              style: FilledButton.styleFrom(
                backgroundColor: Brand.blue,
                padding: const EdgeInsets.symmetric(horizontal: 26),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(
    String t,
    int flex, {
    TextAlign a = TextAlign.center,
    bool head = false,
    bool bold = false,
  }) => Expanded(
    flex: flex,
    child: Text(
      t,
      textAlign: a,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontWeight: head || bold ? FontWeight.w800 : FontWeight.w500,
        fontSize: head ? 14 : 15,
        color: const Color(0xFF0B2A6B),
      ),
    ),
  );

  Widget _table() {
    return _card(
      Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFE6EFFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _cell('No', 1, head: true),
                _cell('Produk', 6, a: TextAlign.left, head: true),
                _cell('Qty', 2, head: true),
                _cell('Harga Beli', 3, a: TextAlign.right, head: true),
                _cell('Subtotal', 3, a: TextAlign.right, head: true),
                _cell('Action', 3, head: true),
              ],
            ),
          ),
          if (_temp.isEmpty)
            const Padding(
              padding: EdgeInsets.all(34),
              child: Text(
                'Belum ada item',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          else
            for (var i = 0; i < _temp.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: i.isOdd ? const Color(0xFFF5F9FF) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _cell('${i + 1}', 1, bold: true),
                    Expanded(
                      flex: 6,
                      child: Row(
                        children: [
                          _lead(Icons.inventory_2_outlined, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              asStr(_temp[i]['product_name']),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: Color(0xFF0B2A6B),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFDDE6F3)),
                          ),
                          child: Text(
                            asStr(_temp[i]['qty']),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    _cell(rpPhp(_temp[i]['price']), 3, a: TextAlign.right),
                    _cell(
                      rpPhp(_temp[i]['sub_total']),
                      3,
                      a: TextAlign.right,
                      bold: true,
                    ),
                    Expanded(
                      flex: 3,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconAction(
                            icon: Icons.edit_outlined,
                            tooltip: 'Edit',
                            onPressed: () => _edit(_temp[i]),
                          ),
                          const SizedBox(width: 8),
                          IconAction(
                            icon: Icons.delete_outline,
                            tooltip: 'Hapus',
                            color: AppColors.danger,
                            onPressed: () => _delete(_temp[i]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
      padding: const EdgeInsets.all(14),
    );
  }

  Widget _notes() => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.sticky_note_2_outlined, color: Brand.blue),
            SizedBox(width: 10),
            Text(
              'Catatan',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _remark,
          maxLength: 300,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Opsional...'),
        ),
      ],
    ),
  );

  Widget _summary() {
    final items = _temp.fold<int>(0, (a, r) => a + asInt(r['qty']));
    return _card(
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _lead(Icons.calculate_outlined, size: 44),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  'Total Item',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              Text(
                '$items',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total Pembelian',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
              Text(
                rupiah(_footer),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Brand.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _cancel,
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Batal'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 6,
                child: SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Simpan Pembelian'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Brand.blue,
                      shape: const StadiumBorder(),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return SubPage(
      title: 'Tambah Pembelian',
      icon: Icons.shopping_cart_outlined,
      subtitle: 'Input transaksi pembelian barang dari supplier',
      child: ListView(
        children: [
          _card(
            Row(
              children: [
                _lead(Icons.calendar_month_outlined),
                const SizedBox(width: 16),
                SizedBox(
                  width: 320,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_label('Tanggal'), _readonly(date)],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _entry(),
          const SizedBox(height: 14),
          _table(),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth < 900) {
                return Column(
                  children: [_notes(), const SizedBox(height: 14), _summary()],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 6, child: _notes()),
                    const SizedBox(width: 14),
                    Expanded(flex: 4, child: _summary()),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
