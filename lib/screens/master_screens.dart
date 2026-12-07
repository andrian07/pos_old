import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'barcode_preview_screen.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../services/master_service.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';
import '../widgets/product_image.dart';

enum MasterKind {
  product('Product', Icons.inventory_2_outlined),
  user('User', Icons.people_outline),
  category('Category', Icons.category_outlined),
  unit('Unit', Icons.straighten),
  supplier('Supplier', Icons.local_shipping_outlined);

  final String title;
  final IconData icon;
  const MasterKind(this.title, this.icon);
}

/// Satu layar daftar + tambah/ubah/hapus untuk setiap master data.
class MasterListScreen extends StatefulWidget {
  final MasterKind kind;
  const MasterListScreen({super.key, required this.kind});

  @override
  State<MasterListScreen> createState() => _MasterListScreenState();
}

class _MasterListScreenState extends State<MasterListScreen> {
  final _svc = MasterService();
  List<Map<String, dynamic>> _rows = [];
  bool _onlyZero = false;
  bool _loading = true;

  MasterKind get kind => widget.kind;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List<Map<String, dynamic>>> _fetch() {
    switch (kind) {
      case MasterKind.product:
        return _svc.products();
      case MasterKind.user:
        return _svc.users();
      case MasterKind.category:
        return _svc.categories();
      case MasterKind.unit:
        return _svc.units();
      case MasterKind.supplier:
        return _svc.suppliers();
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await guarded(context, _fetch);
    if (!mounted) return;
    setState(() {
      _rows = rows ?? _rows;
      _loading = false;
    });
  }

  /// Jalankan aksi tulis lalu muat ulang daftar.
  Future<void> _write(Future<String?> Function() action) async {
    final err = await guarded(context, action);
    if (!mounted) return;
    if (err != null) {
      await showError(context, err);
      return;
    }
    showToast(context, 'Saved!');
    _load();
  }

  // ---- Nama & id baris per jenis -------------------------------------

  String _nameOf(Map<String, dynamic> r) {
    switch (kind) {
      case MasterKind.product:
        return asStr(r['product_name']);
      case MasterKind.user:
        return asStr(r['user_name']);
      case MasterKind.category:
        return asStr(r['category_name']);
      case MasterKind.unit:
        return asStr(r['unit_name']);
      case MasterKind.supplier:
        return asStr(r['supplier_name']);
    }
  }

  int _idOf(Map<String, dynamic> r) {
    switch (kind) {
      case MasterKind.product:
        return asInt(r['product_id']);
      case MasterKind.user:
        return asInt(r['user_id']);
      case MasterKind.category:
        return asInt(r['category_id']);
      case MasterKind.unit:
        return asInt(r['unit_id']);
      case MasterKind.supplier:
        return asInt(r['supplier_id']);
    }
  }

  // ---- Aksi -----------------------------------------------------------

  Future<void> _addOrEdit([Map<String, dynamic>? row]) async {
    final id = row == null ? null : _idOf(row);
    switch (kind) {
      case MasterKind.user:
        final res = await formDialog(
          context,
          title: row == null
              ? 'Tambah User'
              : 'Edit ${_nameOf(row)} (password direset ke 12345)',
          fields: [
            FormFieldSpec(
              'username',
              'Username',
              initial: row == null ? '' : _nameOf(row),
            ),
            FormFieldSpec(
              'role',
              'Role',
              initial: row == null ? '' : asStr(row['user_role']),
              options: [
                for (final r in const ['Kasir', 'Waiters', 'Kitchen', 'SPV'])
                  (r, r),
                // Opsi sama dengan form web; Owner hanya muncul saat mengedit akun Owner.
                if (row != null && asStr(row['user_role']) == 'Owner')
                  ('Owner', 'Owner'),
              ],
            ),
          ],
        );
        if (res == null) return;
        await _write(
          () => _svc.saveUser(
            id: id,
            username: res['username']!,
            role: res['role']!,
          ),
        );
      case MasterKind.category:
        final res = await formDialog(
          context,
          title: row == null ? 'Tambah Category' : 'Edit ${_nameOf(row)}',
          fields: [
            FormFieldSpec(
              'name',
              'Nama Category',
              initial: row == null ? '' : _nameOf(row),
            ),
          ],
        );
        if (res == null) return;
        await _write(() => _svc.saveCategory(id: id, name: res['name']!));
      case MasterKind.unit:
        final res = await formDialog(
          context,
          title: row == null ? 'Tambah Unit' : 'Edit ${_nameOf(row)}',
          fields: [
            FormFieldSpec(
              'name',
              'Nama Unit',
              initial: row == null ? '' : _nameOf(row),
            ),
          ],
        );
        if (res == null) return;
        await _write(() => _svc.saveUnit(id: id, name: res['name']!));
      case MasterKind.supplier:
        final res = await formDialog(
          context,
          title: row == null ? 'Tambah Supplier' : 'Edit ${_nameOf(row)}',
          fields: [
            FormFieldSpec(
              'name',
              'Nama',
              initial: row == null ? '' : _nameOf(row),
            ),
            FormFieldSpec(
              'address',
              'Alamat',
              initial: row == null ? '' : asStr(row['supplier_address']),
            ),
            FormFieldSpec(
              'phone',
              'Telp',
              initial: row == null ? '' : asStr(row['supplier_phone']),
            ),
          ],
        );
        if (res == null) return;
        await _write(
          () => _svc.saveSupplier(
            id: id,
            name: res['name']!,
            address: res['address']!,
            phone: res['phone']!,
          ),
        );
      case MasterKind.product:
        await _editProduct(row);
    }
  }

  Future<void> _editProduct(Map<String, dynamic>? row) async {
    final cats = await guarded(context, _svc.categories);
    if (!mounted) return;
    final units = await guarded(context, _svc.units);
    if (cats == null || units == null || !mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _ProductFormDialog(
        row: row,
        categories: cats,
        units: units,
        svc: _svc,
      ),
    );
    if (saved == true && mounted) {
      showToast(context, 'Saved!');
      _load();
    }
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    final ok = await confirmDialog(
      context,
      text: "Apakah Anda Yakin Menghapus '${_nameOf(row)}' ?",
      confirmLabel: 'Hapus',
    );
    if (!ok || !mounted) return;
    final id = _idOf(row);
    await _write(() {
      switch (kind) {
        case MasterKind.product:
          return _svc.deleteProduct(id);
        case MasterKind.user:
          return _svc.deleteUser(id);
        case MasterKind.category:
          return _svc.deleteCategory(id);
        case MasterKind.unit:
          return _svc.deleteUnit(id);
        case MasterKind.supplier:
          return _svc.deleteSupplier(id);
      }
    });
  }

  void _printBarcode(Map<String, dynamic> row) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BarcodePreviewScreen(
          name: _nameOf(row),
          code: asStr(row['product_code']),
          price: asInt(row['product_price']),
        ),
      ),
    );
  }

  Future<void> _reset(Map<String, dynamic> row) async {
    final ok = await confirmDialog(
      context,
      text: "Reset password '${_nameOf(row)}' menjadi 12345 ?",
      confirmLabel: 'Reset',
    );
    if (!ok || !mounted) return;
    await _write(() => _svc.resetPassword(_idOf(row)));
  }

  String get _subtitle {
    switch (kind) {
      case MasterKind.product:
        return 'Kelola data produk, kategori, harga jual dan stok';
      case MasterKind.user:
        return 'Kelola pengguna dan hak akses';
      case MasterKind.category:
        return 'Kelola kategori produk';
      case MasterKind.unit:
        return 'Kelola satuan produk';
      case MasterKind.supplier:
        return 'Kelola data supplier';
    }
  }

  // ---- Tabel ----------------------------------------------------------

  List<DataColumnSpec> get _columns {
    const action = DataColumnSpec(
      'Action',
      icon: Icons.settings_outlined,
      flex: 1.15,
    );
    switch (kind) {
      case MasterKind.product:
        return const [
          DataColumnSpec(
            'Kode Product',
            icon: Icons.view_week_outlined,
            flex: 1.15,
          ),
          DataColumnSpec('Nama', icon: Icons.inventory_2_outlined, flex: 1.3),
          DataColumnSpec('Kategori', icon: Icons.layers_outlined),
          DataColumnSpec('Qty', icon: Icons.inventory_2_outlined, flex: .7),
          DataColumnSpec('Harga Jual', icon: Icons.sell_outlined),
          DataColumnSpec('Gambar', icon: Icons.image_outlined, flex: .8),
          action,
        ];
      case MasterKind.user:
        return const [
          DataColumnSpec('Username', icon: Icons.person_outline),
          DataColumnSpec('Role', icon: Icons.badge_outlined),
          DataColumnSpec(
            'Tanggal Terdaftar',
            icon: Icons.calendar_today_outlined,
          ),
          action,
        ];
      case MasterKind.category:
        return const [
          DataColumnSpec('Nama Category', icon: Icons.layers_outlined, flex: 3),
          action,
        ];
      case MasterKind.unit:
        return const [
          DataColumnSpec('Nama Unit', icon: Icons.straighten, flex: 3),
          action,
        ];
      case MasterKind.supplier:
        return const [
          DataColumnSpec('Kode Supplier', icon: Icons.view_week_outlined),
          DataColumnSpec('Nama', icon: Icons.local_shipping_outlined),
          DataColumnSpec('Alamat', icon: Icons.location_on_outlined, flex: 1.5),
          DataColumnSpec('Telp', icon: Icons.phone_outlined),
          action,
        ];
    }
  }

  /// Nilai pengurutan per kolom (selaras dengan [_columns]); Action tidak diurutkan.
  List<Object?> _sortValues(Map<String, dynamic> r) {
    switch (kind) {
      case MasterKind.product:
        return [
          asStr(r['product_code']),
          asStr(r['product_name']),
          asStr(r['category_name']),
          asInt(r['product_stock']),
          asInt(r['product_price']),
          asStr(r['product_image']),
          null,
        ];
      case MasterKind.user:
        return [
          asStr(r['user_name']),
          asStr(r['user_role']),
          asStr(r['user_created']),
          null,
        ];
      case MasterKind.category:
        return [asStr(r['category_name']), null];
      case MasterKind.unit:
        return [asStr(r['unit_name']), null];
      case MasterKind.supplier:
        return [
          asStr(r['supplier_code']),
          asStr(r['supplier_name']),
          asStr(r['supplier_address']),
          asStr(r['supplier_phone']),
          null,
        ];
    }
  }

  List<Widget> _cells(Map<String, dynamic> r) {
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconAction(
          icon: Icons.edit,
          tooltip: 'Edit',
          color: const Color(0xFFFFB020),
          compact: true,
          onPressed: () => _addOrEdit(r),
        ),
        if (kind == MasterKind.user)
          IconAction(
            icon: Icons.lock_reset,
            tooltip: 'Reset password',
            compact: true,
            onPressed: () => _reset(r),
          ),
        IconAction(
          icon: Icons.delete,
          tooltip: 'Hapus',
          color: const Color(0xFFEF3B3B),
          compact: true,
          onPressed: () => _delete(r),
        ),
        if (kind == MasterKind.product)
          IconAction(
            icon: Icons.view_week,
            tooltip: 'Cetak Barcode',
            compact: true,
            onPressed: () => _printBarcode(r),
          ),
      ],
    );
    const bold = TextStyle(fontWeight: FontWeight.w800, fontSize: 15);
    switch (kind) {
      case MasterKind.product:
        return [
          _Pill(asStr(r['product_code'])),
          Text(asStr(r['product_name']), style: bold),
          _Pill(asStr(r['category_name'])),
          _Pill(
            "${asInt(r['product_stock'])} ${asStr(r['unit_name'])}".trim(),
            muted: true,
          ),
          Text(rpId(r['product_price']), style: bold),
          _ImageCell(r['product_image']?.toString()),
          actions,
        ];
      case MasterKind.user:
        return [
          Text(asStr(r['user_name']), style: bold),
          _Pill(asStr(r['user_role'])),
          Text(dateDMY(r['user_created'])),
          actions,
        ];
      case MasterKind.category:
        return [Text(asStr(r['category_name']), style: bold), actions];
      case MasterKind.unit:
        return [Text(asStr(r['unit_name']), style: bold), actions];
      case MasterKind.supplier:
        return [
          _Pill(asStr(r['supplier_code'])),
          Text(asStr(r['supplier_name']), style: bold),
          Text(asStr(r['supplier_address'])),
          Text(asStr(r['supplier_phone'])),
          actions,
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    return SubPage(
      title: 'Master ${kind.title}',
      icon: kind.icon,
      subtitle: _subtitle,
      showBack: false,
      actions: [
        HeaderButton(
          icon: Icons.add,
          label: 'Tambah',
          onPressed: () => _addOrEdit(),
        ),
        HeaderButton(
          icon: Icons.sync,
          label: 'Reload',
          primary: false,
          onPressed: _load,
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (kind == MasterKind.product) _stockFilter(),
                Expanded(child: _table()),
              ],
            ),
    );
  }

  List<Map<String, dynamic>> get _visible =>
      kind == MasterKind.product && _onlyZero
      ? [
          for (final r in _rows)
            if (asInt(r['product_stock']) <= 0) r,
        ]
      : _rows;

  Widget _stockFilter() {
    final zero = _rows.where((r) => asInt(r['product_stock']) <= 0).length;
    Widget chip(String label, bool sel, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(right: 10),
      child: ChoiceChip(
        label: Text(label),
        selected: sel,
        onSelected: (_) => onTap(),
        selectedColor: Brand.blue,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w700,
          color: sel ? Colors.white : const Color(0xFF0B2A6B),
        ),
        showCheckmark: false,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          chip(
            'Semua (${_rows.length})',
            !_onlyZero,
            () => setState(() => _onlyZero = false),
          ),
          chip(
            'Stok 0 ($zero)',
            _onlyZero,
            () => setState(() => _onlyZero = true),
          ),
        ],
      ),
    );
  }

  Widget _table() {
    final rows = _visible;
    return DataTableCard(
      columns: _columns,
      searchText: [for (final r in rows) r.values.map(asStr).join(' ')],
      rows: [for (final r in rows) _cells(r)],
      sortValues: [for (final r in rows) _sortValues(r)],
      rowVerticalPadding: 8,
      verticalLines: false,
      searchHint: 'Search ${kind.title.toLowerCase()}...',
    );
  }
}

// ---------------------------------------------------------------------------

class _ProductFormDialog extends StatefulWidget {
  final Map<String, dynamic>? row;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> units;
  final MasterService svc;
  const _ProductFormDialog({
    required this.row,
    required this.categories,
    required this.units,
    required this.svc,
  });

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  late final TextEditingController _code;
  late final TextEditingController _name;
  late final TextEditingController _cogs;
  late final TextEditingController _price;
  String? _category;
  String? _unit;
  String _reduce = 'Y';
  String? _imagePath;
  bool _busy = false;

  bool get _editing => widget.row != null;

  @override
  void initState() {
    super.initState();
    final r = widget.row;
    _code = TextEditingController(
      text: r == null ? '' : asStr(r['product_code']),
    );
    _name = TextEditingController(
      text: r == null ? '' : asStr(r['product_name']),
    );
    _cogs = TextEditingController(
      text: r == null ? '' : '${asInt(r['product_cogs'])}',
    );
    _price = TextEditingController(
      text: r == null ? '' : '${asInt(r['product_price'])}',
    );
    if (r != null) {
      _category = asStr(r['category_id']);
      _unit = asStr(r['unit_id']);
      _reduce = asStr(r['reduce_stock']) == 'N' ? 'N' : 'Y';
    }
  }

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _cogs.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final f = await FilePicker.pickFile(type: FileType.image);
    if (f?.path != null) setState(() => _imagePath = f!.path);
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _category == null || _unit == null) {
      await showError(context, 'Nama, kategori, dan unit wajib diisi');
      return;
    }
    setState(() => _busy = true);
    final ok = await guarded(context, () async {
      await widget.svc.saveProduct(
        id: _editing ? asInt(widget.row!['product_id']) : null,
        code: _code.text.trim(),
        name: _name.text.trim(),
        categoryId: asInt(_category),
        unitId: asInt(_unit),
        cogs: asInt(_cogs.text),
        price: asInt(_price.text),
        reduceStock: _reduce,
        imagePath: _imagePath,
      );
      return true;
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok == true) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return AlertDialog(
      title: Text(
        _editing
            ? 'Edit ${asStr(widget.row!['product_name'])}'
            : 'Tambah Product',
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _code,
                decoration: const InputDecoration(
                  labelText: 'Kode Product / Barcode',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Nama Product'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: [
                  for (final c in widget.categories)
                    DropdownMenuItem(
                      value: asStr(c['category_id']),
                      child: Text(asStr(c['category_name'])),
                    ),
                ],
                onChanged: (v) => setState(() => _category = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _unit,
                decoration: const InputDecoration(labelText: 'Unit'),
                items: [
                  for (final u in widget.units)
                    DropdownMenuItem(
                      value: asStr(u['unit_id']),
                      child: Text(asStr(u['unit_name'])),
                    ),
                ],
                onChanged: (v) => setState(() => _unit = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _cogs,
                inputFormatters: digits,
                decoration: const InputDecoration(
                  labelText: 'Harga Modal',
                  prefixText: 'Rp  ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _price,
                inputFormatters: digits,
                decoration: const InputDecoration(
                  labelText: 'Harga Jual',
                  prefixText: 'Rp  ',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _reduce,
                decoration: const InputDecoration(labelText: 'Stock'),
                items: const [
                  DropdownMenuItem(value: 'Y', child: Text('Potong Stock')),
                  DropdownMenuItem(
                    value: 'N',
                    child: Text('Tidak Potong Stock'),
                  ),
                ],
                onChanged: (v) => setState(() => _reduce = v ?? 'Y'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Pilih Gambar'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _imagePath == null
                          ? (_editing
                                ? 'Gambar tidak diubah'
                                : 'Belum ada gambar')
                          : _imagePath!.split(RegExp(r'[\\/]')).last,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

/// Badge pil untuk kode, kategori, role, dan qty.
class _Pill extends StatelessWidget {
  final String text;
  final bool muted;
  const _Pill(this.text, {this.muted = false});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const Text('-');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: muted ? const Color(0xFFEFF3F9) : const Color(0xFFDCEAFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: muted ? AppColors.text : Brand.blue,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

/// Gambar produk; bila kosong tampil kotak ikon abu-abu kecil.
class _ImageCell extends StatelessWidget {
  final String? file;
  const _ImageCell(this.file);

  @override
  Widget build(BuildContext context) {
    if (file != null && file!.isNotEmpty) {
      return ProductImage(file: file, size: 40, radius: 8);
    }
    return Container(
      width: 60,
      height: 32,
      decoration: BoxDecoration(
        color: const Color(0xFFE6ECF5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(
        Icons.image_outlined,
        size: 22,
        color: Color(0xFF9AA8C0),
      ),
    );
  }
}
