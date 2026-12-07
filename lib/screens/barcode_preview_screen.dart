import 'package:barcode/barcode.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/barcode_printer.dart';
import '../widgets/common.dart';
import '../widgets/decor.dart';

/// Preview cetak barcode (padanan views/pages/printbarcode.php):
/// jumlah, kolom per baris, geser kolom, ukuran font nama/kode/harga, lalu cetak.
class BarcodePreviewScreen extends StatefulWidget {
  final String name;
  final String code;
  final int price;
  const BarcodePreviewScreen({
    super.key,
    required this.name,
    required this.code,
    required this.price,
  });

  @override
  State<BarcodePreviewScreen> createState() => _BarcodePreviewScreenState();
}

class _BarcodePreviewScreenState extends State<BarcodePreviewScreen> {
  static const _navy = Color(0xFF0B1F4D);
  static const _line = Color(0xFFC9DCF7);
  static const double _mmPerPx = 0.2646;

  BarcodeSettings _s = BarcodeSettings();
  final _qty = TextEditingController(text: '3');
  bool _printing = false;

  int get _count => (int.tryParse(_qty.text) ?? 0).clamp(0, 999);

  @override
  void initState() {
    super.initState();
    BarcodeSettings.load().then((v) {
      if (mounted) setState(() => _s = v);
    });
  }

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  void _change(void Function() f) {
    setState(f);
    _s.save();
  }

  double _round(double v) => (v * 10).round() / 10;

  void _setQty(int v) => setState(() => _qty.text = '${v.clamp(1, 999)}');

  Future<void> _print() async {
    if (_count == 0) return;
    setState(() => _printing = true);
    try {
      await BarcodePrinter.printLabels(
        name: widget.name,
        code: widget.code,
        price: widget.price,
        qty: _count,
        settings: _s,
      );
    } catch (e) {
      if (mounted) await showError(context, 'Barcode gagal dicetak: $e');
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  // ---- Kontrol --------------------------------------------------------

  Widget _field(IconData icon, String label, Widget control) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: Brand.blue),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: _navy,
              fontSize: 15,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      control,
    ],
  );

  Widget _stepBtn(IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: 40,
      height: 44,
      child: Icon(icon, size: 20, color: _navy),
    ),
  );

  /// Pil dengan tombol di kiri-kanan dan nilai di tengah.
  Widget _stepper({
    required Widget center,
    required VoidCallback onMinus,
    required VoidCallback onPlus,
    IconData minus = Icons.remove,
    IconData plus = Icons.add,
    double width = 190,
  }) => Container(
    width: width,
    height: 46,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _line),
      boxShadow: Brand.softShadow(.08),
    ),
    child: Row(
      children: [
        _stepBtn(minus, onMinus),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              border: Border.symmetric(
                vertical: BorderSide(color: Color(0xFFE3ECFA)),
              ),
            ),
            alignment: Alignment.center,
            child: center,
          ),
        ),
        _stepBtn(plus, onPlus),
      ],
    ),
  );

  Widget _valueText(String t) => Text(
    t,
    style: const TextStyle(
      fontWeight: FontWeight.w700,
      color: _navy,
      fontSize: 15,
    ),
  );

  Widget _offsetField(int i) => _field(
    Icons.keyboard_double_arrow_left,
    'Kolom ${i + 1}',
    _stepper(
      minus: Icons.chevron_left,
      plus: Icons.chevron_right,
      onMinus: () => _change(() => _s.offsets[i] = _round(_s.offsets[i] - 0.5)),
      onPlus: () => _change(() => _s.offsets[i] = _round(_s.offsets[i] + 0.5)),
      center: _valueText('${_s.offsets[i].toStringAsFixed(1)}mm'),
      width: 208,
    ),
  );

  Widget _sizeField(
    IconData icon,
    String label,
    double value,
    void Function(double) set,
  ) => _field(
    icon,
    label,
    _stepper(
      onMinus: () => _change(() => set(_round((value - 0.5).clamp(2, 20)))),
      onPlus: () => _change(() => set(_round((value + 0.5).clamp(2, 20)))),
      center: _valueText(value.toStringAsFixed(1)),
    ),
  );

  Widget _controls() => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .93),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: Brand.softBorder),
      boxShadow: Brand.softShadow(.10),
    ),
    child: Wrap(
      spacing: 28,
      runSpacing: 18,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        _field(
          Icons.layers_outlined,
          'Jumlah',
          _stepper(
            onMinus: () => _setQty(_count - 1),
            onPlus: () => _setQty(_count + 1),
            center: SizedBox(
              width: 60,
              child: TextField(
                controller: _qty,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _navy,
                  fontSize: 15,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
        ),
        _field(
          Icons.grid_view_outlined,
          'Kolom',
          Container(
            width: 176,
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _line),
              boxShadow: Brand.softShadow(.08),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _s.columns,
                isExpanded: true,
                items: [
                  for (final n in const [1, 2, 3])
                    DropdownMenuItem(value: n, child: Text('$n')),
                ],
                onChanged: (v) => _change(() => _s.columns = v ?? 3),
              ),
            ),
          ),
        ),
        for (var i = 0; i < _s.columns; i++) _offsetField(i),
        _sizeField(
          Icons.title,
          'Font Nama',
          _s.nameSize,
          (v) => _s.nameSize = v,
        ),
        _sizeField(
          Icons.view_week_outlined,
          'Font Kode',
          _s.codeSize,
          (v) => _s.codeSize = v,
        ),
        _sizeField(
          Icons.text_fields,
          'Font Harga',
          _s.priceSize,
          (v) => _s.priceSize = v,
        ),
        OutlinedButton.icon(
          onPressed: () => _change(() => _s = BarcodeSettings()),
          icon: const Icon(Icons.refresh),
          label: const Text(
            'Reset Semua',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: _navy,
            side: const BorderSide(color: _line),
            backgroundColor: Colors.white,
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
          ),
        ),
        FilledButton.icon(
          onPressed: _printing || _count == 0 ? null : _print,
          icon: const Icon(Icons.print),
          label: const Text(
            'Cetak',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF12D26B),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 18),
          ),
        ),
      ],
    ),
  );

  // ---- Preview --------------------------------------------------------

  Widget _label(int col, double k) {
    TextStyle st(double px, {bool bold = false}) => TextStyle(
      fontSize: px * _mmPerPx * k,
      height: 1.15,
      color: Colors.black,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      fontFamily: 'Arial',
    );
    Widget line(String t, TextStyle s) => Text(
      t,
      maxLines: 1,
      overflow: TextOverflow.clip,
      softWrap: false,
      textAlign: TextAlign.center,
      style: s,
    );
    return Container(
      width: BarcodePrinter.cellW * k,
      height: BarcodePrinter.cellH * k,
      margin: EdgeInsets.only(left: _s.offsets[col] * k),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          line(widget.name, st(_s.nameSize)),
          SizedBox(height: .3 * k),
          CustomPaint(
            size: Size(
              BarcodePrinter.barcodeW * k,
              BarcodePrinter.barcodeH * k,
            ),
            painter: _BarcodePainter(
              BarcodePrinter.barcodeFor(widget.code),
              widget.code,
            ),
          ),
          line(widget.code, st(_s.codeSize)),
          line(
            BarcodePrinter.rupiah(widget.price),
            st(_s.priceSize, bold: true),
          ),
        ],
      ),
    );
  }

  Widget _row(int start, double k) {
    final cols = _s.columns;
    return Container(
      width: BarcodePrinter.cellW * cols * k,
      height: BarcodePrinter.cellH * k,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          for (var i = 0; i < cols; i++) ...[
            if (start + i < _count)
              Positioned(
                left: i * BarcodePrinter.cellW * k,
                top: 0,
                child: _label(i, k),
              ),
            if (i > 0)
              Positioned(
                left: i * BarcodePrinter.cellW * k,
                top: 0,
                bottom: 0,
                child: const VerticalDivider(width: 1, color: _line),
              ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cols = _s.columns;
    final rows = (_count / cols).ceil();
    return Scaffold(
      body: AppBackdrop(
        child: Column(
          children: [
            HeaderBackground(
              child: SizedBox(
                height: 104,
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.view_week_outlined,
                        color: Colors.white,
                        size: 46,
                      ),
                      const SizedBox(width: 14),
                      const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Preview Cetak Barcode',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Atur jumlah, kolom, margin, dan tampilan sebelum dicetak',
                            style: TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Transform.translate(
                  offset: const Offset(0, -12),
                  child: Column(
                    children: [
                      _controls(),
                      const SizedBox(height: 22),
                      LayoutBuilder(
                        builder: (context, c) {
                          // Skala agar baris label memenuhi lebar kartu (maks. 15 px/mm seperti zoom web).
                          final k =
                              ((c.maxWidth - 64) /
                                      (BarcodePrinter.cellW * cols))
                                  .clamp(4.0, 15.0);
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(28),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .93),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: Brand.softBorder),
                              boxShadow: Brand.softShadow(.10),
                            ),
                            child: Column(
                              children: [
                                for (var r = 0; r < rows; r++)
                                  _row(r * cols, k),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarcodePainter extends CustomPainter {
  final Barcode barcode;
  final String data;
  _BarcodePainter(this.barcode, this.data);

  @override
  void paint(Canvas canvas, Size s) {
    final paint = Paint()..color = Colors.black;
    try {
      for (final e in barcode.make(
        data,
        width: s.width,
        height: s.height,
        drawText: false,
      )) {
        if (e is BarcodeBar && e.black) {
          canvas.drawRect(
            Rect.fromLTWH(e.left, e.top, e.width, e.height),
            paint,
          );
        }
      }
    } catch (_) {
      // kode tidak valid untuk jenis barcode ini: biarkan kosong
    }
  }

  @override
  bool shouldRepaint(covariant _BarcodePainter old) => old.data != data;
}
