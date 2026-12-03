import 'package:flutter/material.dart';

import '../data/pet_photos.dart';
import '../theme/app_theme.dart';

class AppPhoto extends StatelessWidget {
  const AppPhoto(
    this.source, {
    super.key,
    required this.size,
    this.fallback = Icons.person_outline,
  });

  final String source;
  final double size;
  final IconData fallback;

  @override
  Widget build(BuildContext context) {
    final path = resolvePetPhoto(source);
    final ImageProvider provider = path.startsWith('assets/')
        ? AssetImage(path)
        : NetworkImage(path);
    return Image(
      image: provider,
      width: size,
      height: size,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox.square(
        dimension: size,
        child: ColoredBox(
          color: AppTheme.borderGray,
          child: Icon(fallback, size: size * 0.55),
        ),
      ),
    );
  }
}
