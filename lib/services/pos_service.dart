import '../core/api_client.dart';
import '../core/util.dart';
import '../models/models.dart';

/// Pembungkus endpoint Pos/* dan Login/* yang sudah ada di CodeIgniter.
class PosService {
  final ApiClient _api = ApiClient.instance;

  // --- Auth -----------------------------------------------------------

  /// Login/processlogin. Mengembalikan pesan error, atau null bila sukses.
  Future<String?> login(String username, String password) async {
    final res = await _api.postForm('Login/processlogin', {
      'username': username,
      'password': password,
    });
    return isOk(res) ? null : msgOf(res, 'Username Atau Password Salah');
  }

  Future<SessionUser> me() async {
    final res = await _api.getJson('Api/me');
    return SessionUser.fromJson(Map<String, dynamic>.from(res['data']));
  }

  Future<void> logout() async {
    try {
      await _api.getJson('Login/processlogout');
    } catch (_) {
      // processlogout membalas redirect; hasilnya tidak penting.
    }
    await _api.clearSession();
  }

  /// Changepass/save. Mengembalikan pesan error atau null.
  Future<String?> changePassword(String oldPass, String newPass) async {
    final res = await _api.postForm('Changepass/save', {
      'old_pass': oldPass,
      'new_pass': newPass,
    });
    return isOk(res) ? null : msgOf(res);
  }

  // --- Produk ---------------------------------------------------------

  Future<List<ProductCategory>> categories() async {
    final res = await _api.getJson('Api/categories');
    return rowsOf(res['data']).map(ProductCategory.fromJson).toList();
  }

  Future<List<Product>> products(int categoryId) async {
    final res = await _api.postForm('Pos/get_product', {'id': categoryId});
    return rowsOf(res).map(Product.fromJson).toList();
  }

  Future<List<Product>> searchProducts(String text) async {
    final res = await _api.postForm('Pos/get_product_type', {'text': text});
    return rowsOf(res).map(Product.fromJson).toList();
  }

  Future<List<Product>> scanProduct(String code) async {
    final res = await _api.postForm('Pos/get_product_type_scan', {
      'text': code,
    });
    return rowsOf(res).map(Product.fromJson).toList();
  }

  // --- Keranjang (temp_sales) ----------------------------------------

  Future<List<CartItem>> cart() async {
    final res = await _api.postForm('Pos/get_temp');
    return rowsOf(res).map(CartItem.fromJson).toList();
  }

  Future<CartTotals> totals() async {
    final res = await _api.postForm('Pos/get_sub_total');
    final msg = rowsOf(res is Map ? res['msg'] : null);
    final first = msg.isEmpty ? <String, dynamic>{} : msg.first;
    return CartTotals(
      subtotal: asInt(first['total_price']),
      total: asInt(res is Map ? res['total'] : 0),
      tableNo: first['table_no'] == null ? '0' : asStr(first['table_no']),
    );
  }

  /// Setiap aksi keranjang mengembalikan pesan error atau null bila sukses.
  Future<String?> addTemp(int id, int price, {String tableNo = '0'}) async =>
      _act(
        await _api.postForm('Pos/processaddtemp', {
          'id': id,
          'price': price,
          'table_no': tableNo,
        }),
      );

  Future<String?> minusTemp(int id, int price) async =>
      _act(await _api.postForm('Pos/delete_temp', {'id': id, 'price': price}));

  Future<String?> plusTemp(int id, int price) async =>
      _act(await _api.postForm('Pos/plus_temp', {'id': id, 'price': price}));

  Future<String?> removeTemp(int id) async =>
      _act(await _api.postForm('Pos/remove_temp', {'id': id}));

  Future<String?> editNotes(int id, String text) async => _act(
    await _api.postForm('Pos/edit_notes', {
      'noted_id': id,
      'message_text': text,
    }),
  );

  Future<String?> clearTransaction() async =>
      _act(await _api.postForm('Pos/cleartransaction'));

  String? _act(dynamic res) => isOk(res) ? null : msgOf(res);

  // --- Pembayaran -----------------------------------------------------

  /// Pos/savetransaction. Mengembalikan nomor invoice (code_trx) atau melempar [ApiException].
  Future<String> saveTransaction({
    required String paymentType,
    required int subtotal,
    required int total,
    required String tableNoCf,
    int promo = 0,
  }) async {
    final res = await _api.postForm('Pos/savetransaction', {
      'paymentType': paymentType,
      'subtotal': subtotal,
      'tax': 0,
      'promo': promo,
      'total': total,
      'table_no_cf': tableNoCf,
    });
    if (!isOk(res)) throw ApiException(msgOf(res, 'Gagal menyimpan transaksi'));
    return asStr(res['code_trx']);
  }

  // --- Daftar transaksi -----------------------------------------------

  Future<List<Map<String, dynamic>>> transactions() async {
    final res = await _api.getJson('Api/transactions');
    return rowsOf(res['data']);
  }

  /// Pos/deletetransaction (membatalkan transaksi + mengembalikan stok).
  Future<String?> cancelTransaction(int id) async =>
      _act(await _api.postForm('Pos/deletetransaction', {'id': id}));

  /// Baris struk (join transaction, detail, product, user) untuk satu invoice.
  Future<List<Map<String, dynamic>>> receipt(String inv) async {
    final res = await _api.getJson('Api/receipt', query: {'inv': inv});
    return rowsOf(res['data']);
  }

  Future<List<Map<String, dynamic>>> receiptRepeat(int transactionId) async {
    final res = await _api.getJson(
      'Api/receipt_repeat',
      query: {'id': transactionId},
    );
    if (!isOk(res)) throw ApiException(msgOf(res));
    return rowsOf(res['data']);
  }
}
