import 'package:flutter/material.dart';

import '../core/api_client.dart';

/// Gambar produk dari assets/img/products/`file`; ikon bila kosong/gagal dimuat.
class ProductImage extends StatelessWidget {
  final String? file;
  final double size;
  final double radius;
  const ProductImage({
    super.key,
    required this.file,
    this.size = 48,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final url = ApiClient.instance.productImage(file);
    final placeholder = Container(
      width: size,
      height: size,
      color: const Color(0xFFEFF1F5),
      child: Icon(
        Icons.image_outlined,
        size: size * 0.45,
        color: const Color(0xFFB0B5C3),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url == null
          ? placeholder
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: (size * 2).round(),
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
