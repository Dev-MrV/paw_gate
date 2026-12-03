import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Quick-action chips for common pet service searches.
class QuickActionChips extends StatelessWidget {
  final void Function(String category) onChipTapped;
  final bool isLoading;

  const QuickActionChips({
    super.key,
    required this.onChipTapped,
    this.isLoading = false,
  });

  static const _chips = [
    ('🏥', 'Nearby Vets', 'veterinary clinic'),
    ('🦴', 'Pet Stores', 'pet shop'),
    ('🌿', 'Dog Parks', 'dog park'),
    ('🏨', 'Animal Hospitals', 'animal hospital'),
    ('✂️', 'Groomers', 'dog grooming'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: _chips.map((c) {
          final (emoji, label, query) = c;
          return GestureDetector(
            onTap: isLoading ? null : () => onChipTapped(query),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderGray),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 6, offset: const Offset(0, 2)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 5),
                  Text(label, style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.primaryCharcoal, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
