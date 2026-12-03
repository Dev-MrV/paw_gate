import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_back_scope.dart';
import '../../../core/providers/map_provider.dart';
import '../../../core/providers/app_provider.dart';
import '../../../core/models/search_result.dart';
import 'widgets/map_search_bar.dart';
import 'widgets/map_permission_banner.dart';
import 'widgets/search_result_panel.dart';
import 'widgets/tapped_location_panel.dart';
import 'widgets/nearby_services_list.dart';
import 'widgets/quick_action_chips.dart';

/// Full-featured OSM Map screen with Nominatim search, reverse geocoding,
/// and nearby pet services. Uses MapProvider for all state management.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  bool _mapReady = false;
  AppBackScope? _backScope;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _backScope = AppBackScope.maybeOf(context);
    _backScope?.onRegister(2, _handleBackPressed);
  }

  bool _handleBackPressed() {
    final mp = context.read<MapProvider>();
    if (mp.showSearchDropdown) {
      _searchFocus.unfocus();
      mp.onSearchChanged('');
      return true;
    }
    if (mp.mapMode == MapMode.reverseGeocode || mp.tappedLocation != null) {
      mp.dismissTappedLocation();
      return true;
    }
    if (mp.mapMode == MapMode.selectedPlace ||
        mp.mapMode == MapMode.searchResults ||
        mp.selectedSearchResult != null) {
      _searchController.clear();
      _searchFocus.unfocus();
      mp.clearSearch();
      return true;
    }
    return false;
  }

  Future<void> _init() async {
    final mp = context.read<MapProvider>();
    await mp.initLocation();
    if (_mapReady && mounted) {
      _moveCameraTo(mp.userLat, mp.userLng);
    }
    // Pass empty list so the result is never contaminated by mock data
    await mp.loadNearbyServices([]);
    if (mounted) {
      context.read<AppProvider>().setNearbyServices(mp.nearbyServices);
    }
  }

  void _moveCameraTo(double lat, double lng, {double zoom = 14.0}) {
    _mapController.move(LatLng(lat, lng), zoom);
  }

  @override
  void dispose() {
    _backScope?.onUnregister(2);
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MapProvider>(
      builder: (context, mp, _) {
        // Move camera when a search result is selected
        if (mp.selectedSearchResult != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _moveCameraTo(
              mp.selectedSearchResult!.lat,
              mp.selectedSearchResult!.lon,
              zoom: 16,
            );
          });
        }
        // Move camera when a location is tapped
        if (mp.tappedLocation != null && mp.mapMode == MapMode.reverseGeocode) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _moveCameraTo(mp.tappedLocation!.lat, mp.tappedLocation!.lon, zoom: 15);
          });
        }

        return Scaffold(
          backgroundColor: AppTheme.bgBase,
          body: Stack(
            children: [
              // ── OSM Flutter Map ────────────────────────────────────────
              _buildMap(mp),

              // ── Top Search Overlay ─────────────────────────────────────
              Positioned(
                top: 0, left: 0, right: 0,
                child: Column(
                  children: [
                    MapSearchBar(
                      controller: _searchController,
                      focusNode: _searchFocus,
                      onChanged: (q) => mp.onSearchChanged(q),
                      onBack: widget.onBack == null
                          ? null
                          : () {
                              if (!_handleBackPressed()) {
                                widget.onBack?.call();
                              }
                            },
                      onClear: () {
                        _searchController.clear();
                        mp.clearSearch();
                        _searchFocus.unfocus();
                        _moveCameraTo(mp.userLat, mp.userLng);
                      },
                    ),
                    // Permission banners
                    MapPermissionBanner(status: mp.locationStatus),
                    // Search dropdown
                    if (mp.showSearchDropdown)
                      _buildSearchDropdown(mp),
                  ],
                ),
              ),

              // ── Quick Action Chips (bottom-left area of map) ───────────
              if (mp.mapMode == MapMode.browsing && !mp.showSearchDropdown)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 80,
                  left: 12, right: 12,
                  child: QuickActionChips(
                    onChipTapped: (category) => mp.quickSearchCategory(category),
                    isLoading: mp.isLoadingSearch,
                  ),
                ),

              // ── FAB: Re-center to user ─────────────────────────────────
              Positioned(
                right: 14,
                bottom: _bottomPanelHeight(mp) + 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'recenter',
                      backgroundColor: Colors.white,
                      elevation: 3,
                      onPressed: () async {
                        await mp.recenterToUser();
                        _moveCameraTo(mp.userLat, mp.userLng);
                      },
                      child: const Icon(Icons.my_location, color: AppTheme.brandTeal, size: 20),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'refresh',
                      backgroundColor: Colors.white,
                      elevation: 3,
                      onPressed: () async {
                        mp.clearSearch();
                        _searchController.clear();
                        final ap = context.read<AppProvider>();
                        await mp.loadNearbyServices(ap.nearbyServices);
                        _moveCameraTo(mp.userLat, mp.userLng);
                      },
                      child: mp.isLoadingNearby
                          ? const SizedBox(
                              width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.brandTeal),
                            )
                          : const Icon(Icons.refresh, color: AppTheme.primaryCharcoal, size: 20),
                    ),
                  ],
                ),
              ),

              // ── Bottom Panel: context-aware ────────────────────────────
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: _buildBottomPanel(mp),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── OSM Map widget ────────────────────────────────────────────────────────
  Widget _buildMap(MapProvider mp) {
    final searchMarkers = _buildSearchMarkers(mp);
    final serviceMarkers = _buildServiceMarkers(mp);

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: LatLng(mp.userLat, mp.userLng),
        initialZoom: 14,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
        ),
        onMapReady: () {
          setState(() => _mapReady = true);
          _moveCameraTo(mp.userLat, mp.userLng);
        },
        onTap: (tapPosition, point) {
          if (mp.showSearchDropdown) {
            mp.onSearchChanged('');
            return;
          }
          mp.onMapTap(point.latitude, point.longitude);
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.pawsgate.app',
          maxZoom: 19,
          minZoom: 3,
          tileBuilder: (context, tileWidget, tile) => tileWidget,
        ),
        MarkerLayer(markers: [
          // User location
          Marker(
            point: LatLng(mp.userLat, mp.userLng),
            width: 44, height: 44,
            child: _UserLocationMarker(),
          ),
          ...serviceMarkers,
          ...searchMarkers,
          // Tapped location
          if (mp.tappedLocation != null)
            Marker(
              point: LatLng(mp.tappedLocation!.lat, mp.tappedLocation!.lon),
              width: 40, height: 40,
              child: _TapMarker(),
            ),
        ]),
        RichAttributionWidget(
          attributions: [
            TextSourceAttribution('© OpenStreetMap contributors'),
          ],
        ),
      ],
    );
  }

  List<Marker> _buildServiceMarkers(MapProvider mp) {
    return mp.filteredServices.map((s) => Marker(
      point: LatLng(s.lat, s.lng),
      width: 36, height: 36,
      child: GestureDetector(
        onTap: () {
          mp.dismissTappedLocation();
          _moveCameraTo(s.lat, s.lng, zoom: 16);
        },
        child: _ServiceMarker(type: s.type),
      ),
    )).toList();
  }

  List<Marker> _buildSearchMarkers(MapProvider mp) {
    if (mp.selectedSearchResult == null) return [];
    final r = mp.selectedSearchResult!;
    return [
      Marker(
        point: LatLng(r.lat, r.lon),
        width: 40, height: 40,
        child: const _SearchResultMarker(),
      ),
    ];
  }

  // ── Bottom panel height for FAB positioning ────────────────────────────────
  double _bottomPanelHeight(MapProvider mp) {
    if (mp.mapMode == MapMode.selectedPlace && mp.selectedSearchResult != null) return 220;
    if (mp.mapMode == MapMode.reverseGeocode && mp.tappedLocation != null) return 180;
    if (mp.mapMode == MapMode.searchResults || mp.mapMode == MapMode.browsing) return 260;
    return 60;
  }

  // ── Contextual bottom panel ───────────────────────────────────────────────
  Widget _buildBottomPanel(MapProvider mp) {
    if (mp.mapMode == MapMode.selectedPlace && mp.selectedSearchResult != null) {
      return SearchResultPanel(
        result: mp.selectedSearchResult!,
        onDismiss: () {
          mp.clearSearch();
          _searchController.clear();
        },
        onNavigate: () => _moveCameraTo(
          mp.selectedSearchResult!.lat,
          mp.selectedSearchResult!.lon,
          zoom: 17,
        ),
      );
    }

    if (mp.mapMode == MapMode.reverseGeocode && mp.tappedLocation != null) {
      return TappedLocationPanel(
        result: mp.tappedLocation!,
        isLoading: mp.isReverseGeocoding,
        onDismiss: mp.dismissTappedLocation,
      );
    }

    // Default: show nearby services list
    return NearbyServicesList(
      services: mp.filteredServices,
      activeFilter: mp.activeServiceFilter,
      activeRadius: mp.activeRadius,
      isLoading: mp.isLoadingNearby,
      error: mp.nearbyError,
      onFilterChanged: (f) => mp.setServiceFilter(f),
      onRadiusChanged: (r) {
        final ap = context.read<AppProvider>();
        mp.setRadius(r, ap.nearbyServices);
      },
      onServiceTapped: (s) {
        _moveCameraTo(s.lat, s.lng, zoom: 16);
        mp.dismissTappedLocation();
      },
    );
  }

  Widget _buildSearchDropdown(MapProvider mp) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderGray),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: mp.isLoadingSearch
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator(color: AppTheme.brandTeal, strokeWidth: 2)),
            )
          : mp.searchError != null
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    const Icon(Icons.search_off, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Expanded(child: Text(mp.searchError!, style: AppTheme.bodyStyle(fontSize: 11))),
                  ]),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: mp.searchResults.length,
                  separatorBuilder: (_, index) => const Divider(height: 1, indent: 48),
                  itemBuilder: (context, i) {
                    final result = mp.searchResults[i];
                    return _SearchResultTile(
                      result: result,
                      onTap: () {
                        mp.selectSearchResult(result);
                        _searchController.text = result.shortDisplayName;
                        _searchFocus.unfocus();
                      },
                    );
                  },
                ),
    );
  }
}

// ── Marker widgets ────────────────────────────────────────────────────────────

class _UserLocationMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.brandTeal,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [BoxShadow(color: AppTheme.brandTeal.withValues(alpha: 0.45), blurRadius: 10, spreadRadius: 2)],
      ),
      child: const Icon(Icons.person_pin_circle, color: Colors.white, size: 22),
    );
  }
}

class _ServiceMarker extends StatelessWidget {
  final String type;
  const _ServiceMarker({required this.type});

  Color get _color {
    switch (type) {
      case 'hospital': return Colors.red.shade600;
      case 'store': return Colors.amber.shade700;
      case 'grooming': return AppTheme.brandOrange;
      case 'boarding': return Colors.indigo.shade600;
      case 'park': return Colors.green.shade600;
      default: return Colors.grey.shade600;
    }
  }

  IconData get _icon {
    switch (type) {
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
    return Container(
      decoration: BoxDecoration(
        color: _color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6)],
      ),
      child: Icon(_icon, color: Colors.white, size: 16),
    );
  }
}

class _SearchResultMarker extends StatelessWidget {
  const _SearchResultMarker();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.primaryCharcoal,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 8)],
      ),
      child: const Icon(Icons.place, color: Colors.white, size: 20),
    );
  }
}

class _TapMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.brandOrange,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: [BoxShadow(color: AppTheme.brandOrange.withValues(alpha: 0.4), blurRadius: 10)],
      ),
      child: const Icon(Icons.touch_app, color: Colors.white, size: 18),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final SearchResult result;
  final VoidCallback onTap;

  const _SearchResultTile({required this.result, required this.onTap});

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'amenity': return Icons.place;
      case 'shop': return Icons.storefront;
      case 'leisure': return Icons.park;
      case 'highway': return Icons.map;
      default: return Icons.location_on_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppTheme.bgBase,
        child: Icon(_iconForCategory(result.category), size: 16, color: AppTheme.brandTeal),
      ),
      title: Text(
        result.shortDisplayName,
        style: AppTheme.headingStyle(fontSize: 12),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        result.secondaryText,
        style: AppTheme.bodyStyle(fontSize: 10),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    );
  }
}
