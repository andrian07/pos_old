import 'dart:async';

import 'package:flutter/material.dart';

import '../core/util.dart';
import '../services/report_service.dart';

/// Pilihan hasil autocomplete (produk yang memotong stok).
class StockProduct {
  final int id;
  final String name;
  final int stock;
  final String code;
  StockProduct(this.id, this.name, this.stock, [this.code = '']);
}

/// Kolom produk dengan saran dari Purchase/search_product (nama atau kode),
/// muncul otomatis saat mengetik.
class ProductAutocomplete extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function(StockProduct) onSelected;
  final VoidCallback onCleared;
  final String? hint;

  const ProductAutocomplete({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSelected,
    required this.onCleared,
    this.hint,
  });

  @override
  State<ProductAutocomplete> createState() => _ProductAutocompleteState();
}

class _ProductAutocompleteState extends State<ProductAutocomplete> {
  final _svc = ReportService();
  Timer? _debounce;
  int _seq = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<Iterable<StockProduct>> _search(String text) {
    final term = text.trim();
    final c = Completer<Iterable<StockProduct>>();
    _debounce?.cancel();
    final id = ++_seq;
    if (term.isEmpty) {
      c.complete(const []);
      return c.future;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () async {
      try {
        final rows = await _svc.searchStockProducts(term);
        c.complete(
          id != _seq
              ? const <StockProduct>[]
              : rows.map(
                  (r) => StockProduct(
                    asInt(r['product_id']),
                    asStr(r['value']),
                    asInt(r['product_stock']),
                    asStr(r['product_code']),
                  ),
                ),
        );
      } catch (_) {
        c.complete(const <StockProduct>[]);
      }
    });
    return c.future;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => RawAutocomplete<StockProduct>(
        textEditingController: widget.controller,
        focusNode: widget.focusNode,
        displayStringForOption: (o) => o.name,
        optionsBuilder: (v) => _search(v.text),
        onSelected: widget.onSelected,
        fieldViewBuilder: (context, ctrl, node, onSubmit) => TextField(
          controller: ctrl,
          focusNode: node,
          decoration: InputDecoration(
            labelText: widget.hint == null ? 'Product' : null,
            hintText: widget.hint,
            suffixIcon: const Icon(Icons.search),
          ),
          // Mengetik ulang membatalkan produk yang sudah terpilih.
          onChanged: (_) => widget.onCleared(),
        ),
        optionsViewBuilder: (context, onSelect, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: 300,
                minWidth: box.maxWidth,
                maxWidth: box.maxWidth,
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  for (final o in options)
                    ListTile(
                      dense: true,
                      title: Text(
                        o.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: o.code.isEmpty ? null : Text(o.code),
                      trailing: Text('Stok ${o.stock}'),
                      onTap: () => onSelect(o),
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
