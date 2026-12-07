import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api_client.dart';
import '../core/util.dart';
import '../models/models.dart';

/// Dashboard, laporan, purchase dan opname.
class ReportService {
  final ApiClient _api = ApiClient.instance;

  String? _act(dynamic res) => isOk(res) ? null : msgOf(res);

  // --- Dashboard ------------------------------------------------------
  Future<Map<String, dynamic>> dashboard() async {
    final res = await _api.getJson('Api/dashboard');
    if (res is Map && asInt(res['code']) == 403)
      throw ApiException('Page Not Found');
    return Map<String, dynamic>.from(res['data']);
  }

  // --- Cetak laporan kasir (Printreport) ------------------------------
  Future<({Map<String, dynamic> summary, List<Map<String, dynamic>> items})>
  printReport(String start, String end) async {
    final res = await _api.getJson(
      'Api/print_report',
      query: {'date_start': start, 'date_end': end},
    );
    final data = Map<String, dynamic>.from(res['data']);
    final summary = rowsOf(data['summary']);
    return (
      summary: summary.isEmpty ? <String, dynamic>{} : summary.first,
      items: rowsOf(data['items']),
    );
  }

  // --- Laporan Excel (Report/*_excell) --------------------------------
  /// Unduh file xlsx dari endpoint lama, simpan ke folder Downloads, lalu buka.
  Future<String> downloadExcel(
    String path,
    Map<String, dynamic> query,
    String fileName,
  ) async {
    final bytes = await _api.download(path, query: query);
    return saveAndOpen(bytes, fileName);
  }

  /// Simpan [bytes] ke folder Downloads lalu buka dengan aplikasi bawaan.
  Future<String> saveAndOpen(List<int> bytes, String fileName) async {
    final dir = await getDownloadsDirectory() ?? await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await launchUrl(Uri.file(file.path));
    return file.path;
  }

  /// Api/sales_report: satu baris per transaksi (inv, created_at, user_name,
  /// total_qty, transaction_total) pada rentang tanggal; [waiters] null = semua kasir.
  Future<List<Map<String, dynamic>>> salesReport(
    String start,
    String end, {
    String? waiters,
  }) async {
    final res = await _api.getJson(
      'Api/sales_report',
      query: {
        'start_date': start,
        'end_date': end,
        if (waiters != null) 'waiters': waiters,
      },
    );
    if (!isOk(res)) throw ApiException(msgOf(res));
    return rowsOf(res['data']);
  }

  // --- Purchase -------------------------------------------------------
  Future<List<Map<String, dynamic>>> purchases() async =>
      rowsOf((await _api.getJson('Api/purchases'))['data']);

  Future<({Map<String, dynamic> header, List<Map<String, dynamic>> detail})>
  purchaseDetail(String inv) async {
    final res = await _api.getJson('Api/purchase_detail', query: {'id': inv});
    final data = Map<String, dynamic>.from(res['data']);
    final header = rowsOf(data['header']);
    return (
      header: header.isEmpty ? <String, dynamic>{} : header.first,
      detail: rowsOf(data['detail']),
    );
  }

  /// Produk yang bisa dibeli (reduce_stock = Y), setara Purchase/search_product.
  Future<List<Map<String, dynamic>>> searchStockProducts(String term) async {
    final res = await _api.getJson(
      'Purchase/search_product',
      query: {'term': term},
    );
    return rowsOf(res is Map ? res['data'] : null);
  }

  Future<List<Map<String, dynamic>>> tempPurchase() async =>
      rowsOf(await _api.postForm('Purchase/temp_purchase_list'));

  Future<String?> addTempPurchase({
    required int productId,
    required String productName,
    required int qty,
    required int price,
  }) async => _act(
    await _api.postForm('Purchase/addtemppurchase', {
      'product_id': productId,
      'product_name': productName,
      'qty': qty,
      'price': price,
    }),
  );

  Future<String?> deleteTempPurchase(int id) async =>
      _act(await _api.postForm('Purchase/delete_temp', {'id': id}));

  Future<String?> clearTempPurchase() async =>
      _act(await _api.postForm('Purchase/cleartemp'));

  Future<int> purchaseFooterTotal() async {
    final res = await _api.postForm('Purchase/get_footer_total');
    return asInt(res is Map ? res['total'] : 0);
  }

  Future<String?> savePurchase(int total, String remark) async => _act(
    await _api.postForm('Purchase/savepurchase', {
      'footer_total': total,
      'purchase_remark': remark,
    }),
  );

  // --- Opname ---------------------------------------------------------
  Future<List<Map<String, dynamic>>> opnames() async =>
      rowsOf((await _api.getJson('Api/opnames'))['data']);

  Future<({Map<String, dynamic> header, List<Map<String, dynamic>> detail})>
  opnameDetail(String code) async {
    final res = await _api.getJson('Api/opname_detail', query: {'id': code});
    final data = Map<String, dynamic>.from(res['data']);
    final header = rowsOf(data['header']);
    return (
      header: header.isEmpty ? <String, dynamic>{} : header.first,
      detail: rowsOf(data['detail']),
    );
  }

  Future<List<Map<String, dynamic>>> tempOpname() async =>
      rowsOf(await _api.postForm('Opname/temp_opname_list'));

  Future<String?> addTempOpname({
    required int productId,
    required String productName,
    required int stockSystem,
    required int stockFisik,
  }) async => _act(
    await _api.postForm('Opname/addtempopname', {
      'product_id': productId,
      'product_name': productName,
      'stock_system': stockSystem,
      'stock_fisik': stockFisik,
    }),
  );

  Future<String?> deleteTempOpname(int id) async =>
      _act(await _api.postForm('Opname/delete_temp', {'id': id}));

  Future<String?> clearTempOpname() async =>
      _act(await _api.postForm('Opname/cleartemp'));

  Future<String?> saveOpname() async =>
      _act(await _api.postForm('Opname/saveopname'));
}
