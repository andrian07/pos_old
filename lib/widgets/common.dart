import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import 'decor.dart';
import '../state/auth_state.dart';

/// Jalankan [fn]; error jaringan/server ditampilkan dialog "Oops...", dan
/// sesi habis mengembalikan pengguna ke layar login. Mengembalikan null bila gagal.
Future<T?> guarded<T>(BuildContext context, Future<T> Function() fn) async {
  try {
    return await fn();
  } on SessionExpiredException {
    if (context.mounted) context.read<AuthState>().sessionExpired();
  } on ApiException catch (e) {
    if (context.mounted) await showError(context, e.message);
  } catch (e) {
    if (context.mounted) await showError(context, 'Terjadi kesalahan: $e');
  }
  return null;
}

Future<void> showError(BuildContext context, String message) {
  return showDialog<void>(
    context: context,
    builder: (_) => AlertDialog(
      icon: const Icon(Icons.error_outline, color: AppColors.danger, size: 40),
      title: const Text('Oops...'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

void showToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.danger : AppColors.success,
        behavior: SnackBarBehavior.floating,
        width: 360,
      ),
    );
}

Future<bool> confirmDialog(
  BuildContext context, {
  String title = 'Konfirmasi?',
  required String text,
  String confirmLabel = 'Ya',
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(
        Icons.warning_amber_rounded,
        color: Colors.orange,
        size: 40,
      ),
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return res ?? false;
}

const _navyText = Color(0xFF0B1F4D);

/// Ikon & subjudul header per halaman (judul sama dengan label menu).
const Map<String, (IconData, String)> _pageMeta = {
  'Dashboard': (Icons.bar_chart, 'Ringkasan penjualan toko'),
  'List Transaction': (
    Icons.receipt_long_outlined,
    'Riwayat transaksi penjualan',
  ),
  'Laporan': (
    Icons.description_outlined,
    'File Excel disimpan ke folder Downloads',
  ),
  'Cetak Laporan': (Icons.print_outlined, 'Cetak laporan penjualan kasir'),
  'Purchase': (Icons.shopping_bag_outlined, 'Pembelian barang dari supplier'),
  'Opname': (Icons.inventory_2_outlined, 'Penyesuaian stok barang'),
  'Ubah Password': (Icons.key_outlined, 'Perbarui password akun Anda'),
  'Setting': (Icons.settings_outlined, 'Atur printer dan preferensi aplikasi'),
};

/// Header halaman: ikon + judul + subjudul di kiri, tombol aksi di kanan.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> actions;
  final bool showBack;
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.actions = const [],
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    final meta = _pageMeta[title];
    final sub = subtitle ?? meta?.$2;
    return Row(
      children: [
        if (showBack)
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back),
          ),
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Brand.blue, width: 1.5),
            boxShadow: Brand.softShadow(.15),
          ),
          child: Icon(
            icon ?? meta?.$1 ?? Icons.dashboard_outlined,
            size: 30,
            color: Brand.blue,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  color: _navyText,
                ),
              ),
              if (sub != null)
                Text(
                  sub,
                  style: const TextStyle(color: _navyText, fontSize: 13),
                ),
            ],
          ),
        ),
        for (final a in actions)
          Padding(padding: const EdgeInsets.only(left: 12), child: a),
      ],
    );
  }
}

/// Tombol aksi header: [primary] = pil biru bergradasi, selain itu pil putih.
class HeaderButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  const HeaderButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.primary = true,
  });

  @override
  Widget build(BuildContext context) {
    final fg = primary ? Colors.white : _navyText;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: primary ? Brand.buttonGradient : null,
        color: primary ? null : Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: primary ? null : Border.all(color: const Color(0xFFE3ECFA)),
        boxShadow: Brand.softShadow(primary ? .35 : .12),
      ),
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: fg),
        label: Text(
          label,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }
}

/// Kerangka halaman: header (judul + aksi) lalu isi di bawah.
class PageFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> actions;
  final Widget child;
  final bool showBack;
  const PageFrame({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.actions = const [],
    required this.child,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: title,
            subtitle: subtitle,
            icon: icon,
            actions: actions,
            showBack: showBack,
          ),
          const SizedBox(height: 18),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Halaman penuh (push) dengan kerangka yang sama dan tombol kembali.
class SubPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final List<Widget> actions;
  final Widget child;
  final bool showBack;
  const SubPage({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.actions = const [],
    required this.child,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackdrop(
        child: PageFrame(
          title: title,
          subtitle: subtitle,
          icon: icon,
          actions: actions,
          showBack: showBack,
          child: child,
        ),
      ),
    );
  }
}

class DataColumnSpec {
  final String label;
  final bool numeric;
  final IconData? icon;

  /// Lebar relatif kolom.
  final double flex;
  const DataColumnSpec(
    this.label, {
    this.numeric = false,
    this.icon,
    this.flex = 1,
  });
}

/// Tabel dengan pencarian, jumlah baris per halaman, urut kolom, dan pagination
/// (pengganti DataTables di web).
class DataTableCard extends StatefulWidget {
  final List<DataColumnSpec> columns;
  final List<List<Widget>> rows;

  /// Teks yang dicari untuk setiap baris (urutan sama dengan [rows]).
  final List<String> searchText;

  /// Nilai pengurutan per baris/kolom (String atau num). Bila diisi, kolom selain
  /// "Action" bisa diurutkan lewat panah di header.
  final List<List<Object?>>? sortValues;

  /// Bila diisi, isi sel rata atas dengan jarak ini; bila null sel rata tengah.
  final double? rowTopPadding;

  /// Jarak vertikal isi sel (rata tengah); kecilkan untuk baris ringkas.
  final double rowVerticalPadding;

  /// Garis pemisah antar kolom.
  final bool verticalLines;

  /// Placeholder kolom pencarian.
  final String searchHint;
  final Widget? empty;

  const DataTableCard({
    super.key,
    required this.columns,
    required this.rows,
    required this.searchText,
    this.sortValues,
    this.rowTopPadding,
    this.rowVerticalPadding = 14,
    this.verticalLines = true,
    this.searchHint = 'Search...',
    this.empty,
  });

  @override
  State<DataTableCard> createState() => _DataTableCardState();
}

class _DataTableCardState extends State<DataTableCard> {
  String _q = '';
  int _perPage = 10;
  int _page = 0;
  int? _sortCol;
  bool _asc = true;
  final _v = ScrollController();
  final _h = ScrollController();

  @override
  void dispose() {
    _v.dispose();
    _h.dispose();
    super.dispose();
  }

  bool _sortable(DataColumnSpec c) =>
      widget.sortValues != null && c.label != 'Action';

  int _compare(Object? a, Object? b) {
    if (a is num && b is num) return a.compareTo(b);
    return (a?.toString() ?? '').toLowerCase().compareTo(
      (b?.toString() ?? '').toLowerCase(),
    );
  }

  Widget _pageBtn(Widget child, {VoidCallback? onTap, bool active = false}) =>
      Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? null : Colors.white,
              gradient: active ? Brand.buttonGradient : null,
              border: active
                  ? null
                  : Border.all(color: const Color(0xFFE3ECFA)),
              boxShadow: Brand.softShadow(active ? .35 : .08),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Center(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: active
                        ? Colors.white
                        : (onTap == null ? AppColors.muted : _navyText),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );

  Widget _headerCell(int ci) {
    final col = widget.columns[ci];
    final sortable = _sortable(col);
    final active = _sortCol == ci;
    final cell = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (col.icon != null) ...[
            Icon(col.icon, size: 21, color: Brand.blue),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              col.label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: _navyText,
                fontSize: 15,
              ),
            ),
          ),
          if (sortable)
            Icon(
              active
                  ? (_asc ? Icons.arrow_drop_up : Icons.arrow_drop_down)
                  : Icons.unfold_more,
              size: 20,
              color: active ? Brand.blue : const Color(0xFF7FA3DC),
            ),
        ],
      ),
    );
    return SizedBox(
      height: 52,
      child: sortable
          ? InkWell(
              onTap: () => setState(() {
                if (_sortCol == ci) {
                  _asc = !_asc;
                } else {
                  _sortCol = ci;
                  _asc = true;
                }
              }),
              child: cell,
            )
          : cell,
    );
  }

  @override
  Widget build(BuildContext context) {
    final idx = <int>[
      for (var i = 0; i < widget.rows.length; i++)
        if (_q.isEmpty ||
            widget.searchText[i].toLowerCase().contains(_q.toLowerCase()))
          i,
    ];
    if (_sortCol != null && widget.sortValues != null) {
      final c = _sortCol!;
      idx.sort((a, b) {
        final r = _compare(widget.sortValues![a][c], widget.sortValues![b][c]);
        return _asc ? r : -r;
      });
    }
    final pages = (idx.length / _perPage).ceil().clamp(1, 1 << 30);
    final page = _page.clamp(0, pages - 1);
    final from = idx.isEmpty ? 0 : page * _perPage;
    final to = (from + _perPage).clamp(0, idx.length);
    final shown = idx.sublist(from, to);
    final firstNum = (page - 2).clamp(0, (pages - 5).clamp(0, pages));
    final nums = [for (var n = firstNum; n < pages && n < firstNum + 5; n++) n];
    final top = widget.rowTopPadding;

    const line = BorderSide(color: Color(0xFFE8EEF8));
    final table = LayoutBuilder(
      builder: (context, c) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE8EEF8)),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Scrollbar(
            controller: _v,
            child: SingleChildScrollView(
              controller: _v,
              child: Scrollbar(
                controller: _h,
                notificationPredicate: (n) => n.depth == 1,
                child: SingleChildScrollView(
                  controller: _h,
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: c.maxWidth < 900 ? 900 : c.maxWidth,
                    child: Table(
                      border: TableBorder(
                        horizontalInside: line,
                        verticalInside: widget.verticalLines
                            ? line
                            : BorderSide.none,
                      ),
                      defaultVerticalAlignment: top == null
                          ? TableCellVerticalAlignment.middle
                          : TableCellVerticalAlignment.top,
                      columnWidths: {
                        for (var i = 0; i < widget.columns.length; i++)
                          i: FlexColumnWidth(widget.columns[i].flex),
                      },
                      children: [
                        TableRow(
                          decoration: const BoxDecoration(
                            color: Color(0xFFEAF2FF),
                          ),
                          children: [
                            for (var ci = 0; ci < widget.columns.length; ci++)
                              TableCell(
                                verticalAlignment:
                                    TableCellVerticalAlignment.middle,
                                child: _headerCell(ci),
                              ),
                          ],
                        ),
                        for (final i in shown)
                          TableRow(
                            children: [
                              for (var ci = 0; ci < widget.columns.length; ci++)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    16,
                                    top ?? widget.rowVerticalPadding,
                                    16,
                                    top == null
                                        ? widget.rowVerticalPadding
                                        : 18,
                                  ),
                                  child: Align(
                                    alignment: widget.columns[ci].numeric
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: widget.rows[i][ci],
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Brand.softBorder),
        boxShadow: Brand.softShadow(.10),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 6, right: 12),
                child: Icon(
                  Icons.view_list_outlined,
                  color: Brand.blue,
                  size: 28,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Brand.blue.withValues(alpha: .55),
                    width: 1.4,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _perPage,
                    items: [
                      for (final n in const [10, 25, 50, 100])
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (v) => setState(() {
                      _perPage = v ?? 10;
                      _page = 0;
                    }),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Text('entries per page', style: TextStyle(fontSize: 15)),
              const Spacer(),
              SizedBox(
                width: 320,
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, color: AppColors.text),
                    hintText: widget.searchHint,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: Color(0xFFD5E2F5)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(color: Color(0xFFD5E2F5)),
                    ),
                  ),
                  onChanged: (v) => setState(() {
                    _q = v;
                    _page = 0;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: idx.isEmpty
                ? Center(
                    child:
                        widget.empty ??
                        const Text(
                          'Tidak ada data',
                          style: TextStyle(color: AppColors.muted),
                        ),
                  )
                : table,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.info_outline, size: 24, color: _navyText),
                    const SizedBox(width: 12),
                    Text(
                      'Showing ${idx.isEmpty ? 0 : from + 1} to $to of ${idx.length} entries',
                      style: const TextStyle(fontSize: 15),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              _pageBtn(
                const Text('«'),
                onTap: page > 0 ? () => setState(() => _page = 0) : null,
              ),
              _pageBtn(
                const Text('‹'),
                onTap: page > 0 ? () => setState(() => _page = page - 1) : null,
              ),
              for (final n in nums)
                _pageBtn(
                  Text('${n + 1}'),
                  active: n == page,
                  onTap: () => setState(() => _page = n),
                ),
              _pageBtn(
                const Text('›'),
                onTap: page < pages - 1
                    ? () => setState(() => _page = page + 1)
                    : null,
              ),
              _pageBtn(
                const Text('»'),
                onTap: page < pages - 1
                    ? () => setState(() => _page = pages - 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tombol aksi berupa kotak berwarna (edit kuning, hapus merah, lainnya biru).
class IconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color? color;
  final VoidCallback onPressed;

  /// Ukuran ringkas (44x32) untuk baris tabel padat.
  final bool compact;
  const IconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? const Color(0xFF1E88FF);
    final fg = bg.computeLuminance() > .45
        ? const Color(0xFF3A2A00)
        : Colors.white;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          elevation: 3,
          shadowColor: bg.withValues(alpha: .5),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPressed,
            child: SizedBox(
              width: compact ? 44 : 42,
              height: compact ? 32 : 42,
              child: Icon(icon, size: 20, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  const StatusBadge(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Dialog form generik: satu kolom field teks.
Future<Map<String, String>?> formDialog(
  BuildContext context, {
  required String title,
  required List<FormFieldSpec> fields,
}) {
  final controllers = {
    for (final f in fields) f.key: TextEditingController(text: f.initial),
  };
  final selected = {for (final f in fields) f.key: f.initial};
  return showDialog<Map<String, String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: f.options == null
                      ? TextField(
                          controller: controllers[f.key],
                          decoration: InputDecoration(labelText: f.label),
                          keyboardType: f.number
                              ? TextInputType.number
                              : TextInputType.text,
                          autofocus: f == fields.first,
                        )
                      : StatefulBuilder(
                          builder: (ctx, setState) =>
                              DropdownButtonFormField<String>(
                                initialValue:
                                    f.options!.any(
                                      (o) => o.$1 == selected[f.key],
                                    )
                                    ? selected[f.key]
                                    : null,
                                decoration: InputDecoration(labelText: f.label),
                                items: [
                                  for (final o in f.options!)
                                    DropdownMenuItem(
                                      value: o.$1,
                                      child: Text(o.$2),
                                    ),
                                ],
                                onChanged: (v) =>
                                    setState(() => selected[f.key] = v ?? ''),
                              ),
                        ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, {
            for (final f in fields)
              f.key: f.options == null
                  ? controllers[f.key]!.text.trim()
                  : (selected[f.key] ?? ''),
          }),
          child: const Text('Simpan'),
        ),
      ],
    ),
  );
}

class FormFieldSpec {
  final String key;
  final String label;
  final String initial;
  final bool number;

  /// Bila diisi, field tampil sebagai dropdown (nilai, label).
  final List<(String, String)>? options;
  const FormFieldSpec(
    this.key,
    this.label, {
    this.initial = '',
    this.number = false,
    this.options,
  });
}

/// Tombol pagination bulat: « ‹ 1 2 3 › » (halaman berbasis 0).
class Pager extends StatelessWidget {
  final int page;
  final int pages;
  final ValueChanged<int> onPage;
  const Pager({
    super.key,
    required this.page,
    required this.pages,
    required this.onPage,
  });

  Widget _btn(Widget child, {VoidCallback? onTap, bool active = false}) =>
      Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active ? null : Colors.white,
              gradient: active ? Brand.buttonGradient : null,
              border: active
                  ? null
                  : Border.all(color: const Color(0xFFE3ECFA)),
              boxShadow: Brand.softShadow(active ? .35 : .08),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Center(
                child: DefaultTextStyle.merge(
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: active
                        ? Colors.white
                        : (onTap == null ? AppColors.muted : _navyText),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final first = (page - 2).clamp(0, (pages - 5).clamp(0, pages));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _btn(const Text('«'), onTap: page > 0 ? () => onPage(0) : null),
        _btn(const Text('‹'), onTap: page > 0 ? () => onPage(page - 1) : null),
        for (var n = first; n < pages && n < first + 5; n++)
          _btn(Text('${n + 1}'), active: n == page, onTap: () => onPage(n)),
        _btn(
          const Text('›'),
          onTap: page < pages - 1 ? () => onPage(page + 1) : null,
        ),
        _btn(
          const Text('»'),
          onTap: page < pages - 1 ? () => onPage(pages - 1) : null,
        ),
      ],
    );
  }
}
