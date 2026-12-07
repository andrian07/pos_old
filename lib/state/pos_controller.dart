import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/models.dart';
import '../services/pos_service.dart';

/// State layar POS. Seluruh keranjang disimpan di server (tabel temp_sales),
/// persis seperti versi web: setiap aksi memanggil endpoint lalu memuat ulang.
class PosController extends ChangeNotifier {
  final PosService _svc = PosService();

  List<ProductCategory> categories = [];
  List<Product> products = [];
  List<CartItem> cart = [];
  CartTotals totals = CartTotals.empty();

  int selectedCategory = 0;
  String searchText = '';
  bool loadingProducts = false;
  Timer? _debounce;
  int _productSeq = 0;

  // --- Diskon ---------------------------------------------------------
  /// true = persen (%), false = nominal rupiah (Rp).
  bool discountPercent = true;
  int discountInput = 0;

  /// Nominal diskon dalam rupiah; tidak pernah melebihi subtotal.
  int get promo {
    final sub = totals.subtotal;
    final v = discountPercent
        ? sub * discountInput.clamp(0, 100) ~/ 100
        : discountInput;
    return v.clamp(0, sub);
  }

  /// Total yang harus dibayar setelah diskon.
  int get payTotal => totals.total - promo;

  void setDiscountMode(bool percent) {
    discountPercent = percent;
    discountInput = 0;
    notifyListeners();
  }

  void setDiscountInput(int v) {
    discountInput = v < 0 ? 0 : v;
    notifyListeners();
  }

  void resetDiscount() {
    discountInput = 0;
    notifyListeners();
  }

  Future<void> init() async {
    await Future.wait([_loadCategories(), loadProducts(), refreshCart()]);
  }

  Future<void> _loadCategories() async {
    categories = await _svc.categories();
    notifyListeners();
  }

  Future<void> loadProducts() async {
    final seq = ++_productSeq;
    loadingProducts = true;
    notifyListeners();
    try {
      final list = searchText.isEmpty
          ? await _svc.products(selectedCategory)
          : await _svc.searchProducts(searchText);
      if (seq == _productSeq) products = list;
    } finally {
      if (seq == _productSeq) {
        loadingProducts = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshCart() async {
    final results = await Future.wait([_svc.cart(), _svc.totals()]);
    cart = results[0] as List<CartItem>;
    totals = results[1] as CartTotals;
    notifyListeners();
  }

  void selectCategory(int id) {
    selectedCategory = id;
    searchText = '';
    loadProducts();
  }

  /// Pencarian live (web: oninput -> Pos/get_product_type).
  void onSearchChanged(String text) {
    searchText = text;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => loadProducts());
  }

  /// Enter pada kolom cari = scan barcode (Pos/get_product_type_scan).
  /// Mengembalikan pesan error atau null; [found] false bila kode tak ada.
  Future<({String? error, bool found})> scan(String code) async {
    if (code.isEmpty) return (error: null, found: false);
    final list = await _svc.scanProduct(code);
    if (list.isEmpty) return (error: null, found: false);
    final err = await addProduct(list.first);
    return (error: err, found: true);
  }

  Future<String?> addProduct(Product p) =>
      _cartAction(() => _svc.addTemp(p.id, p.price, tableNo: '0'));

  Future<String?> plus(CartItem i) =>
      _cartAction(() => _svc.plusTemp(i.productId, i.price));

  Future<String?> minus(CartItem i) =>
      _cartAction(() => _svc.minusTemp(i.productId, i.price));

  Future<String?> remove(CartItem i) =>
      _cartAction(() => _svc.removeTemp(i.productId));

  Future<String?> setNote(CartItem i, String text) =>
      _cartAction(() => _svc.editNotes(i.productId, text));

  Future<String?> clear() => _cartAction(_svc.clearTransaction);

  Future<String?> _cartAction(Future<String?> Function() action) async {
    try {
      final err = await action();
      if (err != null) return err;
      await refreshCart();
      return null;
    } on SessionExpiredException {
      rethrow;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  /// Bayar: Pos/savetransaction. Mengembalikan nomor invoice, atau melempar ApiException.
  Future<String> pay(String paymentType) async {
    final latest = await _svc.totals();
    // Diskon dihitung ulang dari subtotal terbaru agar konsisten dengan server.
    final sub = latest.subtotal;
    final p =
        (discountPercent
                ? sub * discountInput.clamp(0, 100) ~/ 100
                : discountInput)
            .clamp(0, sub);
    final inv = await _svc.saveTransaction(
      paymentType: paymentType,
      subtotal: sub,
      total: latest.total - p,
      tableNoCf: latest.tableNo,
      promo: p,
    );
    discountInput = 0;
    await Future.wait([refreshCart(), loadProducts()]);
    return inv;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
