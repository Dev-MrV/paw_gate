/// Model representing a place result returned by the Nominatim geocoding API.
class SearchResult {
  final String placeId;
  final String displayName;
  final String name;
  final double lat;
  final double lon;
  final String type;
  final String category;
  final String? address;
  final Map<String, dynamic>? addressDetails;

  const SearchResult({
    required this.placeId,
    required this.displayName,
    required this.name,
    required this.lat,
    required this.lon,
    required this.type,
    required this.category,
    this.address,
    this.addressDetails,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    final addr = json['address'] as Map<String, dynamic>?;
    // Build a concise short name for the result
    final displayName = json['display_name'] as String? ?? '';
    final nameParts = displayName.split(', ');
    final shortName = nameParts.isNotEmpty ? nameParts.first : displayName;

    return SearchResult(
      placeId: json['place_id']?.toString() ?? '',
      displayName: displayName,
      name: json['name'] as String? ?? shortName,
      lat: double.tryParse(json['lat']?.toString() ?? '0') ?? 0,
      lon: double.tryParse(json['lon']?.toString() ?? '0') ?? 0,
      type: json['type'] as String? ?? '',
      category: json['category'] as String? ?? '',
      address: _buildShortAddress(addr),
      addressDetails: addr,
    );
  }

  /// Builds a human-readable short address from Nominatim address components.
  static String? _buildShortAddress(Map<String, dynamic>? addr) {
    if (addr == null) return null;
    final parts = <String>[];
    for (final key in ['road', 'suburb', 'city', 'town', 'village', 'state', 'country']) {
      final val = addr[key] as String?;
      if (val != null && val.isNotEmpty) parts.add(val);
      if (parts.length >= 3) break;
    }
    return parts.isEmpty ? null : parts.join(', ');
  }

  /// Returns a two-part display: the main name and secondary description.
  String get shortDisplayName {
    final parts = displayName.split(', ');
    return parts.isNotEmpty ? parts.first : displayName;
  }

  String get secondaryText {
    final parts = displayName.split(', ');
    if (parts.length <= 1) return '';
    return parts.sublist(1).take(2).join(', ');
  }
}

/// Model for a reverse geocoding result (tap on map).
class ReverseGeocodeResult {
  final double lat;
  final double lon;
  final String displayName;
  final Map<String, dynamic>? addressDetails;

  const ReverseGeocodeResult({
    required this.lat,
    required this.lon,
    required this.displayName,
    this.addressDetails,
  });

  factory ReverseGeocodeResult.fromJson(Map<String, dynamic> json, double lat, double lon) {
    return ReverseGeocodeResult(
      lat: lat,
      lon: lon,
      displayName: json['display_name'] as String? ?? 'Unknown location',
      addressDetails: json['address'] as Map<String, dynamic>?,
    );
  }

  String get shortAddress {
    final addr = addressDetails;
    if (addr == null) return displayName;
    final parts = <String>[];
    for (final key in ['road', 'suburb', 'city', 'town', 'state']) {
      final val = addr[key] as String?;
      if (val != null && val.isNotEmpty) parts.add(val);
    }
    return parts.isEmpty ? displayName : parts.take(3).join(', ');
  }
}
