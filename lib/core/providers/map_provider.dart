import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/search_result.dart';
import '../services/nominatim_service.dart';
import '../services/places_service.dart';
import '../models/nearby_service.dart';

/// Enum to describe the map's current operational mode.
enum MapMode {
  browsing,       // Default: shows nearby services
  searchResults,  // Showing search results
  selectedPlace,  // A single place is selected (search result or tapped location)
  reverseGeocode, // User tapped on map, showing tapped location info
}

/// Enum to describe location permission status.
enum LocationStatus { unknown, requesting, granted, denied, permanentlyDenied, serviceDisabled }

/// State container for the full-featured map/radar screen.
/// Uses ChangeNotifier for Provider-based state management.
class MapProvider extends ChangeNotifier {
  final NominatimService _nominatim = NominatimService();
  final PlacesService _places = PlacesService();

  // ── Location ──────────────────────────────────────────────────────────────
  double userLat = 20.5937; // Default: center of India
  double userLng = 78.9629;
  LocationStatus locationStatus = LocationStatus.unknown;

  // ── Nearby services (Overpass) ────────────────────────────────────────────
  List<NearbyService> nearbyServices = [];
  bool isLoadingNearby = false;
  String? nearbyError;
  int activeRadius = 5000; // meters
  String activeServiceFilter = 'all';

  // ── Search (Nominatim) ────────────────────────────────────────────────────
  List<SearchResult> searchResults = [];
  bool isLoadingSearch = false;
  String? searchError;
  SearchResult? selectedSearchResult;
  bool showSearchDropdown = false;

  // ── Reverse geocode (map tap) ─────────────────────────────────────────────
  ReverseGeocodeResult? tappedLocation;
  bool isReverseGeocoding = false;

  // ── Map mode ──────────────────────────────────────────────────────────────
  MapMode mapMode = MapMode.browsing;

  // ── Search debounce ───────────────────────────────────────────────────────
  Timer? _debounceTimer;
  String _lastQuery = '';

  // ── Recent searches cache ─────────────────────────────────────────────────
  final List<String> _recentSearches = [];
  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  // ─────────────────────────────────────────────────────────────────────────
  // LOCATION
  // ─────────────────────────────────────────────────────────────────────────

  /// Request location permission and get current position.
  Future<void> initLocation() async {
    locationStatus = LocationStatus.requesting;
    notifyListeners();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        locationStatus = LocationStatus.serviceDisabled;
        notifyListeners();
        return;
      }

      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        locationStatus = LocationStatus.permanentlyDenied;
        notifyListeners();
        return;
      }
      if (perm == LocationPermission.denied) {
        locationStatus = LocationStatus.denied;
        notifyListeners();
        return;
      }

      locationStatus = LocationStatus.granted;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 10));

      userLat = pos.latitude;
      userLng = pos.longitude;
      notifyListeners();
    } catch (_) {
      // Permission granted but location failed — keep defaults, still usable
      locationStatus = LocationStatus.granted;
      notifyListeners();
    }
  }

  /// Re-center to current GPS position without re-requesting permission.
  Future<void> recenterToUser() async {
    if (locationStatus != LocationStatus.granted) {
      await initLocation();
      return;
    }
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 6));
      userLat = pos.latitude;
      userLng = pos.longitude;
      notifyListeners();
    } catch (_) {
      // Ignore — just keep current position
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NEARBY SERVICES (Overpass)
  // ─────────────────────────────────────────────────────────────────────────

  /// Load nearby pet services using the Overpass API.
  Future<void> loadNearbyServices(List<NearbyService> fallback) async {
    isLoadingNearby = true;
    nearbyError = null;
    notifyListeners();

    final result = await _places.fetchNearbyServices(
      lat: userLat,
      lng: userLng,
      radiusMeters: activeRadius,
      fallbackServices: fallback,
    );

    nearbyServices = result.services;
    nearbyError = result.fromCache ? result.errorMessage : null;
    isLoadingNearby = false;
    mapMode = MapMode.browsing;
    notifyListeners();
  }

  /// Change the search radius and reload.
  Future<void> setRadius(int meters, List<NearbyService> fallback) async {
    if (activeRadius == meters) return;
    activeRadius = meters;
    await loadNearbyServices(fallback);
  }

  /// Filter nearby services by type.
  void setServiceFilter(String filter) {
    activeServiceFilter = filter;
    notifyListeners();
  }

  List<NearbyService> get filteredServices => activeServiceFilter == 'all'
      ? nearbyServices
      : nearbyServices.where((s) => s.type == activeServiceFilter).toList();

  // ─────────────────────────────────────────────────────────────────────────
  // SEARCH (Nominatim)
  // ─────────────────────────────────────────────────────────────────────────

  /// Debounced search — waits 500ms after user stops typing.
  void onSearchChanged(String query) {
    _debounceTimer?.cancel();
    if (query.trim().isEmpty) {
      searchResults = [];
      showSearchDropdown = false;
      searchError = null;
      notifyListeners();
      return;
    }

    showSearchDropdown = true;
    if (query == _lastQuery) return;

    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    _lastQuery = query;
    isLoadingSearch = true;
    searchError = null;
    notifyListeners();

    try {
      searchResults = await _nominatim.searchPlaces(query);
      if (searchResults.isEmpty) {
        searchError = 'No results found for "$query"';
      }
    } on NominatimException catch (e) {
      searchError = e.message;
      searchResults = [];
    }

    isLoadingSearch = false;
    notifyListeners();
  }

  /// Called when user selects a result from the dropdown.
  void selectSearchResult(SearchResult result) {
    selectedSearchResult = result;
    tappedLocation = null;
    mapMode = MapMode.selectedPlace;
    showSearchDropdown = false;

    // Cache recent search
    final name = result.shortDisplayName;
    _recentSearches.remove(name);
    _recentSearches.insert(0, name);
    if (_recentSearches.length > 5) _recentSearches.removeLast();

    notifyListeners();
  }

  /// Clear search state and return to browsing.
  void clearSearch() {
    searchResults = [];
    selectedSearchResult = null;
    showSearchDropdown = false;
    searchError = null;
    _lastQuery = '';
    mapMode = MapMode.browsing;
    _debounceTimer?.cancel();
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // REVERSE GEOCODING (map tap)
  // ─────────────────────────────────────────────────────────────────────────

  /// Triggered when the user taps on the map at coordinates (lat, lon).
  Future<void> onMapTap(double lat, double lon) async {
    // Dismiss search dropdown
    showSearchDropdown = false;
    selectedSearchResult = null;
    mapMode = MapMode.reverseGeocode;

    isReverseGeocoding = true;
    // Optimistically set tap location with coords
    tappedLocation = ReverseGeocodeResult(
      lat: lat,
      lon: lon,
      displayName: 'Loading address...',
    );
    notifyListeners();

    final result = await _nominatim.reverseGeocode(lat, lon);
    tappedLocation = result ?? ReverseGeocodeResult(
      lat: lat,
      lon: lon,
      displayName: '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}',
    );
    isReverseGeocoding = false;
    notifyListeners();
  }

  /// Dismiss the tapped location panel.
  void dismissTappedLocation() {
    tappedLocation = null;
    mapMode = MapMode.browsing;
    notifyListeners();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // NEARBY QUICK-ACTION SEARCHES (Nominatim)
  // ─────────────────────────────────────────────────────────────────────────

  /// Quick search for a category like "veterinary", "pet shop", etc.
  Future<void> quickSearchCategory(String category) async {
    isLoadingSearch = true;
    searchError = null;
    showSearchDropdown = false;
    selectedSearchResult = null;
    mapMode = MapMode.searchResults;
    notifyListeners();

    try {
      final query = '$category near ${userLat.toStringAsFixed(4)},${userLng.toStringAsFixed(4)}';
      searchResults = await _nominatim.searchPlaces(query, limit: 10);
      if (searchResults.isEmpty) {
        searchError = 'No $category found nearby.';
      }
    } on NominatimException catch (e) {
      searchError = e.message;
      searchResults = [];
    }

    isLoadingSearch = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
