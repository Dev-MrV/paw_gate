import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/map_provider.dart';

/// Shows contextual banners based on location permission state.
class MapPermissionBanner extends StatelessWidget {
  final LocationStatus status;
  const MapPermissionBanner({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case LocationStatus.serviceDisabled:
        return _Banner(
          icon: Icons.location_disabled,
          color: Colors.red.shade600,
          message: 'Location services are disabled on your device.',
          actionLabel: 'Settings',
          onAction: () => Geolocator.openLocationSettings(),
        );
      case LocationStatus.denied:
        return _Banner(
          icon: Icons.location_off,
          color: Colors.orange.shade700,
          message: 'Location permission denied. Tap to grant access.',
          actionLabel: 'Grant',
          onAction: () => Geolocator.requestPermission(),
        );
      case LocationStatus.permanentlyDenied:
        return _Banner(
          icon: Icons.lock_outline,
          color: Colors.red.shade700,
          message: 'Location permanently denied. Enable in App Settings.',
          actionLabel: 'App Settings',
          onAction: () => Geolocator.openAppSettings(),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _Banner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _Banner({
    required this.icon,
    required this.color,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withValues(alpha: 0.1),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: AppTheme.bodyStyle(fontSize: 10, color: color))),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
          child: Text(actionLabel, style: AppTheme.bodyStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }
}
