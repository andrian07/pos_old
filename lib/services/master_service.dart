import 'package:dio/dio.dart';

import '../core/api_client.dart';
import '../core/util.dart';
import '../models/models.dart';

/// Master data: user, kategori, unit, supplier, produk (controller Masterdata).
class MasterService {
  final ApiClient _api = ApiClient.instance;

  String? _act(dynamic res) => isOk(res) ? null : msgOf(res);

  // --- User -----------------------------------------------------------
  Future<List<Map<String, dynamic>>> users() async =>
      rowsOf((await _api.getJson('Api/users'))['data']);

  Future<String?> saveUser({
    int? id,
    required String username,
    required String role,
  }) async => _act(
    await _api.postForm('Masterdata/processadduser', {
      'username': username,
      'userrole': role,
      'actiontype': id == null ? 'add' : 'edit',
      'id': ?id,
    }),
  );

  Future<String?> deleteUser(int id) async =>
      _act(await _api.postForm('Masterdata/delteuser', {'id': id}));

  Future<String?> resetPassword(int id) async =>
      _act(await _api.postForm('Masterdata/resetpass', {'id': id}));

  // --- Kategori -------------------------------------------------------
  Future<List<Map<String, dynamic>>> categories() async =>
      rowsOf((await _api.getJson('Api/categories'))['data']);

  Future<String?> saveCategory({int? id, required String name}) async => _act(
    await _api.postForm('Masterdata/processaddcategory', {
      'categoryname': name,
      'actiontype': id == null ? 'add' : 'edit',
      'id': ?id,
    }),
  );

  Future<String?> deleteCategory(int id) async =>
      _act(await _api.postForm('Masterdata/deltecategory', {'id': id}));

  // --- Unit -----------------------------------------------------------
  Future<List<Map<String, dynamic>>> units() async =>
      rowsOf((await _api.getJson('Api/units'))['data']);

  Future<String?> saveUnit({int? id, required String name}) async => _act(
    await _api.postForm('Masterdata/processaddunit', {
      'unitname': name,
      'actiontype': id == null ? 'add' : 'edit',
      'id': ?id,
    }),
  );

  Future<String?> deleteUnit(int id) async =>
      _act(await _api.postForm('Masterdata/delteunit', {'id': id}));

  // --- Supplier -------------------------------------------------------
  Future<List<Map<String, dynamic>>> suppliers() async =>
      rowsOf((await _api.getJson('Api/suppliers'))['data']);

  Future<String?> saveSupplier({
    int? id,
    required String name,
    required String address,
    required String phone,
  }) async => _act(
    await _api.postForm('Masterdata/processaddsupplier', {
      'suppliername': name,
      'supplieraddress': address,
      'supplierphone': phone,
      'actiontype': id == null ? 'add' : 'edit',
      'id': ?id,
    }),
  );

  Future<String?> deleteSupplier(int id) async =>
      _act(await _api.postForm('Masterdata/deltesupplier', {'id': id}));

  // --- Produk ---------------------------------------------------------
  Future<List<Map<String, dynamic>>> products() async =>
      rowsOf((await _api.getJson('Api/products'))['data']);

  Future<String?> deleteProduct(int id) async =>
      _act(await _api.postForm('Masterdata/delteproduct', {'id': id}));

  /// processaddproduct / processeditproduct membalas redirect, jadi
  /// keberhasilan tidak bisa dibaca dari body. Panggilan hanya melempar
  /// bila server error; layar memuat ulang daftar sesudahnya.
  Future<void> saveProduct({
    int? id,
    required String code,
    required String name,
    required int categoryId,
    required int unitId,
    required int cogs,
    required int price,
    required String reduceStock,
    String? imagePath,
  }) async {
    final editing = id != null;
    final suffix = editing ? '_edit' : '';
    final form = FormData.fromMap({
      if (editing) 'product_id_edit': id,
      'product_code$suffix': code,
      'product_name$suffix': name,
      'product_category$suffix': categoryId,
      'product_unit$suffix': unitId,
      'product_cogs$suffix': cogs,
      'product_price$suffix': price,
      'product_reduce_stock$suffix': reduceStock,
      // Form web selalu mengirim field ini (kosong bila tak ada gambar).
      'screenshoot': imagePath != null
          ? await MultipartFile.fromFile(imagePath)
          : MultipartFile.fromBytes(<int>[], filename: ''),
    });
    await _api.postMultipart(
      editing
          ? 'Masterdata/processeditproduct'
          : 'Masterdata/processaddproduct',
      form,
    );
  }
}
