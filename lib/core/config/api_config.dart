/// API configuration for Paws Gate.
/// OpenStreetMap + Overpass API — completely free, no key required.
class ApiConfig {
  ApiConfig._();

  // ── Overpass API (OpenStreetMap data) ─────────────────────────────────────
  // Public endpoint — free, no authentication needed.
  static const String overpassUrl = 'https://overpass-api.de/api/interpreter';

  // Alternative mirrors if the main one is slow:
  // 'https://overpass.kumi.systems/api/interpreter'
  // 'https://maps.mail.ru/osm/tools/overpass/api/interpreter'

  // ── Nominatim (OSM reverse geocoding) ─────────────────────────────────────
  static String nominatimReverseUrl(double lat, double lng) =>
      'https://nominatim.openstreetmap.org/reverse'
      '?format=json&lat=$lat&lon=$lng&zoom=16&addressdetails=1';

  // ── OSM Tile URL template (for flutter_map) ───────────────────────────────
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static const String osmTileAttribution =
      '© OpenStreetMap contributors';
}
