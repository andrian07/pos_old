import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/util.dart';
import '../services/report_service.dart';
import '../widgets/common.dart';
import '../widgets/product_autocomplete.dart';

class OpnameListScreen extends StatefulWidget {
  const OpnameListScreen({super.key});

  @override
  State<OpnameListScreen> createState() => _OpnameListScreenState();
}

class _OpnameListScreenState extends State<OpnameListScreen> {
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
    final rows = await guarded(context, _svc.opnames);
    if (!mounted) return;
    setState(() {
      _rows = rows ?? _rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Opname',
      actions: [
        FilledButton.icon(
          onPressed: () async {
            await Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const OpnameAddScreen()));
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
                DataColumnSpec('Kode Opname'),
                DataColumnSpec('Tanggal'),
                DataColumnSpec('Status'),
                DataColumnSpec('Action'),
              ],
              searchText: [
                for (final r in _rows)
                  '${r['opname_code']} ${r['hd_opname_date']}',
              ],
              rows: [
                for (final r in _rows)
                  [
                    Text(asStr(r['opname_code'])),
                    Text(dateDMY(r['hd_opname_date'])),
                    asStr(r['hd_opname_status']) == 'Success'
                        ? const StatusBadge('Success', AppColors.success)
                        : StatusBadge(
                            asStr(r['hd_opname_status']),
                            AppColors.danger,
                          ),
                    IconAction(
                      icon: Icons.visibility_outlined,
                      tooltip: 'Detail',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              OpnameDetailScreen(code: asStr(r['opname_code'])),
                        ),
                      ),
                    ),
                  ],
              ],
            ),
    );
  }
}

class OpnameDetailScreen extends StatefulWidget {
  final String code;
  const OpnameDetailScreen({super.key, required this.code});

  @override
  State<OpnameDetailScreen> createState() => _OpnameDetailScreenState();
}

class _OpnameDetailScreenState extends State<OpnameDetailScreen> {
  final _svc = ReportService();
  List<Map<String, dynamic>> _detail = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await guarded(context, () => _svc.opnameDetail(widget.code));
    if (!mounted) return;
    setState(() {
      _detail = res?.detail ?? _detail;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Detail Opname ${widget.code}',
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                Card(
                  child: SizedBox(
                    width: double.infinity,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Produk')),
                        DataColumn(label: Text('Stock Awal'), numeric: true),
                        DataColumn(label: Text('Stock Akhir'), numeric: true),
                        DataColumn(label: Text('Selisih'), numeric: true),
                      ],
                      rows: [
                        for (final d in _detail)
                          DataRow(
                            cells: [
                              DataCell(Text(asStr(d['product_name']))),
                              DataCell(Text(asStr(d['dt_opname_stock_awal']))),
                              DataCell(Text(asStr(d['dt_opname_stock_akhir']))),
                              DataCell(
                                Text(asStr(d['dt_opname_stock_difference'])),
                              ),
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
}

// ---------------------------------------------------------------------------

class OpnameAddScreen extends StatefulWidget {
  const OpnameAddScreen({super.key});

  @override
  State<OpnameAddScreen> createState() => _OpnameAddScreenState();
}

class _OpnameAddScreenState extends State<OpnameAddScreen> {
  final _svc = ReportService();
  final _product = TextEditingController();
  final _productFocus = FocusNode();
  final _system = TextEditingController();
  final _fisik = TextEditingController();

  StockProduct? _selected;
  List<Map<String, dynamic>> _temp = [];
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
    _system.dispose();
    _fisik.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final temp = await guarded(context, _svc.tempOpname);
    if (!mounted) return;
    setState(() => _temp = temp ?? _temp);
  }

  Future<void> _add() async {
    final sel = _selected;
    if (sel == null) {
      await showError(context, 'Silahakan Pilih Produk');
      return;
    }
    if (_fisik.text.isEmpty) {
      await showError(context, 'Stock fisik wajib diisi');
      return;
    }
    final err = await guarded(
      context,
      () => _svc.addTempOpname(
        productId: sel.id,
        productName: sel.name,
        stockSystem: asInt(_system.text),
        stockFisik: asInt(_fisik.text),
      ),
    );
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
      return;
    }
    setState(() {
      _product.clear();
      _system.clear();
      _fisik.clear();
      _selected = null;
    });
    showToast(context, 'Saved!');
    _refresh();
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final err = await guarded(
      context,
      () => _svc.deleteTempOpname(asInt(row['temp_product_id'])),
    );
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
    } else {
      _refresh();
    }
  }

  Future<void> _save() async {
    if (_temp.isEmpty) {
      await showError(context, 'Silahakan Isi Data Terlebih Dahulu!');
      return;
    }
    setState(() => _busy = true);
    final err = await guarded(context, _svc.saveOpname);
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
    await guarded(context, _svc.clearTempOpname);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Tambah Opname',
      child: ListView(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: ProductAutocomplete(
                      controller: _product,
                      focusNode: _productFocus,
                      onSelected: (p) => setState(() {
                        _selected = p;
                        _system.text = '${p.stock}';
                      }),
                      onCleared: () => _selected = null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _system,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Stock System',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _fisik,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'-?\d*')),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Stock Fisik',
                      ),
                      onSubmitted: (_) => _add(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filled(
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                    tooltip: 'Tambah',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: SizedBox(
              width: double.infinity,
              child: _temp.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(28),
                      child: Center(
                        child: Text(
                          'Belum ada item',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    )
                  : DataTable(
                      columns: const [
                        DataColumn(label: Text('Produk')),
                        DataColumn(label: Text('Stock Awal'), numeric: true),
                        DataColumn(label: Text('Stock Akhir'), numeric: true),
                        DataColumn(label: Text('Selisih'), numeric: true),
                        DataColumn(label: Text('Action')),
                      ],
                      rows: [
                        for (final r in _temp)
                          DataRow(
                            cells: [
                              DataCell(Text(asStr(r['temp_product_name']))),
                              DataCell(Text(asStr(r['temp_stock_awal']))),
                              DataCell(Text(asStr(r['temp_stock_akhir']))),
                              DataCell(Text(asStr(r['temp_stock_difference']))),
                              DataCell(
                                IconAction(
                                  icon: Icons.delete_outline,
                                  tooltip: 'Hapus',
                                  color: AppColors.danger,
                                  onPressed: () => _delete(r),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _cancel,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Batal'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: const Icon(Icons.save),
                label: const Text('Simpan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
