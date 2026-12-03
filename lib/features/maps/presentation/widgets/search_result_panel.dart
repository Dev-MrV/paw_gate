import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/search_result.dart';

/// Bottom panel showing details of a selected Nominatim search result.
class SearchResultPanel extends StatelessWidget {
  final SearchResult result;
  final VoidCallback onDismiss;
  final VoidCallback onNavigate;

  const SearchResultPanel({
    super.key,
    required this.result,
    required this.onDismiss,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 20, offset: const Offset(0, -4)),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.brandTeal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.place, color: AppTheme.brandTeal, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(result.shortDisplayName, style: AppTheme.headingStyle(fontSize: 15), maxLines: 2, overflow: TextOverflow.ellipsis),
                    if (result.address != null) ...[
                      const SizedBox(height: 4),
                      Text(result.address!, style: AppTheme.bodyStyle(fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ],
                ),
              ),
              IconButton(icon: const Icon(Icons.close, size: 20, color: Colors.grey), onPressed: onDismiss),
            ],
          ),
          const SizedBox(height: 12),
          // Coordinates
          _InfoRow(icon: Icons.my_location, label: 'Coordinates',
            value: '${result.lat.toStringAsFixed(5)}, ${result.lon.toStringAsFixed(5)}'),
          if (result.type.isNotEmpty)
            _InfoRow(icon: Icons.category_outlined, label: 'Type', value: result.type),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryCharcoal,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: onNavigate,
              icon: const Icon(Icons.navigation_outlined, color: Colors.white, size: 16),
              label: const Text('Zoom to Location', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Text('$label: ', style: AppTheme.bodyStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
        Expanded(child: Text(value, style: AppTheme.monoStyle(fontSize: 10), overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}
