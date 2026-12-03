import 'package:flutter/material.dart';

import '../../../../core/data/product_catalog.dart';
import '../../../../core/models/product.dart';
import '../../../../core/theme/app_theme.dart';

class ProductPhoto extends StatelessWidget {
  const ProductPhoto({
    super.key,
    required this.product,
    this.width,
    this.height,
  });

  final Product product;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    // Look up catalog images for items already saved in the cart or wishlist.
    final source = catalogImageById[product.id] ?? product.image;
    final ImageProvider provider = source.startsWith('assets/')
        ? AssetImage(source)
        : NetworkImage(source);
    return ColoredBox(
      color: const Color(0xFFF7EDE0),
      child: Image(
        image: provider,
        width: width,
        height: height,
        fit: BoxFit.contain,
        semanticLabel: '${product.category} illustration',
        errorBuilder: (_, _, _) => const Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: AppTheme.primaryCharcoal,
          ),
        ),
      ),
    );
  }
}
