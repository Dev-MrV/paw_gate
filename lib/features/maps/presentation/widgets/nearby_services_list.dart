import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/models/nearby_service.dart';

/// Scrollable bottom panel displaying nearby services from Overpass API.
class NearbyServicesList extends StatelessWidget {
  final List<NearbyService> services;
  final String activeFilter;
  final int activeRadius;
  final bool isLoading;
  final String? error;
  final ValueChanged<String> onFilterChanged;
  final ValueChanged<int> onRadiusChanged;
  final ValueChanged<NearbyService> onServiceTapped;

  const NearbyServicesList({
    super.key,
    required this.services,
    required this.activeFilter,
    required this.activeRadius,
    required this.isLoading,
    required this.error,
    required this.onFilterChanged,
    required this.onRadiusChanged,
    required this.onServiceTapped,
  });

  static const _filters = [
    ('all', '🗺️ All'),
    ('hospital', '🏥 Vets'),
    ('store', '🦴 Shops'),
    ('grooming', '✂️ Groomers'),
    ('boarding', '🏡 Boarding'),
    ('park', '🌿 Parks'),
  ];

  static const _radii = [
    (2000, '2 km'),
    (5000, '5 km'),
    (10000, '10 km'),
    (20000, '20 km'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 300),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Center(
              child: Container(width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            ),
          ),

          // Header row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text('Nearby Services', style: AppTheme.headingStyle(fontSize: 13)),
                const SizedBox(width: 6),
                if (isLoading)
                  const SizedBox(width: 14, height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.brandTeal))
                else
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: AppTheme.brandTeal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: Text('${services.length}', style: AppTheme.monoStyle(fontSize: 10, color: AppTheme.brandTeal, fontWeight: FontWeight.bold)),
                  ),
                const Spacer(),
                // Radius selector
                DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: activeRadius,
                    isDense: true,
                    style: AppTheme.bodyStyle(fontSize: 10, color: AppTheme.primaryCharcoal, fontWeight: FontWeight.bold),
                    onChanged: (v) { if (v != null) onRadiusChanged(v); },
                    items: _radii.map((r) {
                      return DropdownMenuItem(value: r.$1, child: Text(r.$2));
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Category filter pills
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              physics: const BouncingScrollPhysics(),
              children: _filters.map((f) {
                final (key, label) = f;
                final active = activeFilter == key;
                return GestureDetector(
                  onTap: () => onFilterChanged(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: active ? AppTheme.primaryCharcoal : Colors.white,
                      border: Border.all(color: active ? AppTheme.primaryCharcoal : AppTheme.borderGray),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(label, style: AppTheme.bodyStyle(
                      fontSize: 10,
                      color: active ? Colors.white : Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                    )),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),

          // Error message
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(children: [
                const Icon(Icons.cloud_off, size: 12, color: AppTheme.brandOrange),
                const SizedBox(width: 6),
                Expanded(child: Text(error!, style: AppTheme.bodyStyle(fontSize: 9, color: AppTheme.brandOrange))),
              ]),
            ),

          // Services list
          Flexible(
            child: isLoading
                ? const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(color: AppTheme.brandTeal, strokeWidth: 2),
                  ))
                : services.isEmpty
                    ? Center(child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('No services found nearby.', style: AppTheme.bodyStyle(fontSize: 11)),
                      ))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                        physics: const BouncingScrollPhysics(),
                        itemCount: services.length,
                        separatorBuilder: (_, index) => const SizedBox(height: 6),
                        itemBuilder: (context, i) {
                          final s = services[i];
                          return _ServiceCard(service: s, onTap: () => onServiceTapped(s));
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final NearbyService service;
  final VoidCallback onTap;

  const _ServiceCard({required this.service, required this.onTap});

  Color get _typeColor {
    switch (service.type) {
      case 'hospital': return Colors.red.shade600;
      case 'store': return Colors.amber.shade700;
      case 'grooming': return AppTheme.brandOrange;
      case 'boarding': return Colors.indigo.shade500;
      case 'park': return Colors.green.shade600;
      default: return Colors.grey.shade600;
    }
  }

  IconData get _typeIcon {
    switch (service.type) {
      case 'hospital': return Icons.local_hospital;
      case 'store': return Icons.storefront;
      case 'grooming': return Icons.content_cut;
      case 'boarding': return Icons.house;
      case 'park': return Icons.park;
      default: return Icons.pets;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppTheme.borderGray),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: _typeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_typeIcon, color: _typeColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service.name, style: AppTheme.headingStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (service.address.isNotEmpty)
                    Text(service.address, style: AppTheme.bodyStyle(fontSize: 9), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (service.statusText.isNotEmpty)
                    Text(service.statusText, style: AppTheme.bodyStyle(fontSize: 9, color: Colors.green.shade600), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${service.distance} km', style: AppTheme.monoStyle(fontSize: 10, color: AppTheme.brandTeal, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.star, size: 10, color: Colors.amber),
                  const SizedBox(width: 2),
                  Text('${service.rating}', style: AppTheme.monoStyle(fontSize: 9)),
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
