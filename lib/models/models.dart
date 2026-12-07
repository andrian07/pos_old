import '../core/util.dart';

class SessionUser {
  final int id;
  final String name;
  final String role;
  SessionUser({required this.id, required this.name, required this.role});

  /// Sama seperti header_pos.php: Owner & SPV adalah admin.
  bool get isAdmin => role == 'Owner' || role == 'SPV';
  bool get isOwner => role == 'Owner';

  factory SessionUser.fromJson(Map<String, dynamic> j) => SessionUser(
    id: asInt(j['user_id']),
    name: asStr(j['user_name']),
    role: asStr(j['user_role']),
  );
}

class ProductCategory {
  final int id;
  final String name;
  ProductCategory({required this.id, required this.name});
  factory ProductCategory.fromJson(Map<String, dynamic> j) => ProductCategory(
    id: asInt(j['category_id']),
    name: asStr(j['category_name']),
  );
}

class Product {
  final int id;
  final String code;
  final String name;
  final int price;
  final int stock;
  final String? image;
  Product({
    required this.id,
    required this.code,
    required this.name,
    required this.price,
    required this.stock,
    this.image,
  });
  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: asInt(j['product_id']),
    code: asStr(j['product_code']),
    name: asStr(j['product_name']),
    price: asInt(j['product_price']),
    stock: asInt(j['product_stock']),
    image: j['product_image']?.toString(),
  );
}

class CartItem {
  final int productId;
  final String name;
  final String? image;
  final int qty;
  final int price;
  final int totalPrice;
  final String noted;
  CartItem({
    required this.productId,
    required this.name,
    required this.image,
    required this.qty,
    required this.price,
    required this.totalPrice,
    required this.noted,
  });
  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
    productId: asInt(j['product_id']),
    name: asStr(j['product_name']),
    image: j['product_image']?.toString(),
    qty: asInt(j['qty']),
    price: asInt(j['price']),
    totalPrice: asInt(j['total_price']),
    noted: asStr(j['noted']),
  );
}

/// Hasil Pos/get_sub_total.
class CartTotals {
  final int subtotal;
  final int total;
  final String tableNo;
  CartTotals({
    required this.subtotal,
    required this.total,
    required this.tableNo,
  });
  static CartTotals empty() => CartTotals(subtotal: 0, total: 0, tableNo: '0');
}

List<Map<String, dynamic>> rowsOf(dynamic v) {
  if (v is! List) return [];
  return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}
