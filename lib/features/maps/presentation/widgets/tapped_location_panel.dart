import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/search_result.dart';

/// Bottom panel shown when the user taps the map (reverse geocoding).
class TappedLocationPanel extends StatelessWidget {
  final ReverseGeocodeResult result;
  final bool isLoading;
  final VoidCallback onDismiss;

  const TappedLocationPanel({
    super.key,
    required this.result,
    required this.isLoading,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.brandOrange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.touch_app, color: AppTheme.brandOrange, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tapped Location', style: AppTheme.headingStyle(fontSize: 13, color: AppTheme.brandOrange)),
                    const SizedBox(height: 2),
                    Text('${result.lat.toStringAsFixed(5)}, ${result.lon.toStringAsFixed(5)}',
                        style: AppTheme.monoStyle(fontSize: 10, color: Colors.grey.shade600)),
                  ],
                ),
              ),
              IconButton(icon: const Icon(Icons.close, size: 20, color: Colors.grey), onPressed: onDismiss),
            ],
          ),
          const SizedBox(height: 10),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.brandTeal)),
                SizedBox(width: 10),
                Text('Fetching address…', style: TextStyle(fontSize: 11, color: Colors.grey)),
              ]),
            )
          else
            Text(
              result.shortAddress,
              style: AppTheme.bodyStyle(fontSize: 12),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
