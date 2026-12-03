import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;

import '../models/nearby_service.dart';

class PlacesResult {
  final List<NearbyService> services;
  final String? errorMessage;
  final bool fromCache;

  const PlacesResult({
    required this.services,
    this.errorMessage,
    this.fromCache = false,
  });
}

/// Fetches real pet-care locations from OpenStreetMap via the Overpass API.
/// Completely free — no API key, no account, no billing.
class PlacesService {
  static const Duration _timeout = Duration(seconds: 25);

  // Multiple Overpass mirrors — tried in order until one responds
  static const List<String> _mirrors = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  ];

  Future<PlacesResult> fetchNearbyServices({
    required double lat,
    required double lng,
    required List<NearbyService> fallbackServices,
    int radiusMeters = 8000,
  }) async {
    final query = _buildQuery(lat, lng, radiusMeters);
    String? lastError;

    for (final mirrorUrl in _mirrors) {
      try {
        // Use GET with ?data= parameter (better Overpass compatibility than POST)
        final uri = Uri.parse(mirrorUrl).replace(
          queryParameters: {'data': query},
        );

        // ignore: avoid_print
        print('[PlacesService] GET $mirrorUrl');

        final response = await http.get(uri, headers: {
          'User-Agent': 'PawsGate/1.0 (com.pawsgate.app)',
          'Accept': 'application/json',
        }).timeout(_timeout);

        // ignore: avoid_print
        print('[PlacesService] HTTP ${response.statusCode}');

        if (response.statusCode != 200) {
          lastError = 'HTTP ${response.statusCode}';
          continue;
        }

        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final elements = (body['elements'] as List<dynamic>? ?? []);

        // ignore: avoid_print
        print('[PlacesService] Got ${elements.length} elements');

        final services = <NearbyService>[];
        final seen = <String>{};

        for (final el in elements) {
          final e = el as Map<String, dynamic>;
          final id = '${e['type']}_${e['id']}';
          if (!seen.add(id)) continue;
          final svc = _parseElement(e, lat, lng);
          if (svc != null) services.add(svc);
        }

        // ignore: avoid_print
        print('[PlacesService] Parsed ${services.length} valid services');

        if (services.isEmpty) {
          return PlacesResult(
            services: [],
            errorMessage:
                'No pet services found within ${radiusMeters ~/ 1000} km. Try increasing the radius.',
            fromCache: false,
          );
        }

        services.sort((a, b) => a.distance.compareTo(b.distance));
        return PlacesResult(services: services);
      } catch (e) {
        lastError = e.toString();
        // ignore: avoid_print
        print('[PlacesService] Mirror $mirrorUrl failed: $e');
        continue;
      }
    }

    // All mirrors failed — return fallback data
    // ignore: avoid_print
    print('[PlacesService] All mirrors failed. Last: $lastError');
    return PlacesResult(
      services: fallbackServices,
      errorMessage:
          'Could not reach map servers. Check your internet connection.\n($lastError)',
      fromCache: true,
    );
  }

  // ── Expanded Overpass QL — catches vets, shops, groomers, parks, shelters ─
  String _buildQuery(double lat, double lng, int radius) => '''
[out:json][timeout:25];
(
  node["amenity"="veterinary"](around:$radius,$lat,$lng);
  way["amenity"="veterinary"](around:$radius,$lat,$lng);
  relation["amenity"="veterinary"](around:$radius,$lat,$lng);
  node["healthcare"="veterinarian"](around:$radius,$lat,$lng);
  way["healthcare"="veterinarian"](around:$radius,$lat,$lng);
  node["shop"="pet"](around:$radius,$lat,$lng);
  way["shop"="pet"](around:$radius,$lat,$lng);
  node["shop"="veterinary"](around:$radius,$lat,$lng);
  node["shop"="grooming"](around:$radius,$lat,$lng);
  way["shop"="grooming"](around:$radius,$lat,$lng);
  node["amenity"="animal_shelter"](around:$radius,$lat,$lng);
  way["amenity"="animal_shelter"](around:$radius,$lat,$lng);
  node["amenity"="animal_boarding"](around:$radius,$lat,$lng);
  node["leisure"="dog_park"](around:$radius,$lat,$lng);
  way["leisure"="dog_park"](around:$radius,$lat,$lng);
);
out center body;
''';

  NearbyService? _parseElement(
      Map<String, dynamic> e, double userLat, double userLng) {
    final tags = e['tags'] as Map<String, dynamic>? ?? {};

    double? pLat = (e['lat'] as num?)?.toDouble();
    double? pLng = (e['lon'] as num?)?.toDouble();

    if (pLat == null || pLng == null) {
      final center = e['center'] as Map<String, dynamic>?;
      pLat = (center?['lat'] as num?)?.toDouble();
      pLng = (center?['lon'] as num?)?.toDouble();
    }
    if (pLat == null || pLng == null) return null;

    final name = tags['name'] as String? ??
        tags['operator'] as String? ??
        _defaultName(tags);
    if (name.isEmpty) return null;

    final type = _resolveType(tags);
    final dist = _haversineKm(userLat, userLng, pLat, pLng);
    final address = _buildAddress(tags);
    final phone = tags['phone'] as String? ?? tags['contact:phone'] as String? ?? '';
    final hours = tags['opening_hours'] as String? ?? '';

    return NearbyService(
      id: '${e['type']}_${e['id']}',
      name: name,
      type: type,
      address: address,
      image: _fallbackImage(type),
      rating: 4.0 + (dist < 1 ? 0.5 : 0.0),
      distance: double.parse(dist.toStringAsFixed(1)),
      contact: phone,
      statusText: hours.isNotEmpty ? hours : 'Open',
      lat: pLat,
      lng: pLng,
    );
  }

  String _defaultName(Map<String, dynamic> tags) {
    final a = tags['amenity'] as String? ?? '';
    final s = tags['shop'] as String? ?? '';
    final h = tags['healthcare'] as String? ?? '';
    if (a == 'veterinary' || h == 'veterinarian' || s == 'veterinary') return 'Veterinary Clinic';
    if (s == 'pet')            return 'Pet Store';
    if (s == 'grooming')       return 'Dog Groomer';
    if (a == 'animal_shelter') return 'Animal Shelter';
    if (a == 'animal_boarding') return 'Pet Boarding';
    if (tags['leisure'] == 'dog_park') return 'Dog Park';
    return '';
  }

  String _buildAddress(Map<String, dynamic> tags) {
    return [
      tags['addr:housenumber'] as String? ?? '',
      tags['addr:street']      as String? ?? '',
      tags['addr:city']        as String? ?? tags['addr:town'] as String? ?? '',
      tags['addr:state']       as String? ?? '',
    ].where((s) => s.isNotEmpty).join(', ');
  }

  String _resolveType(Map<String, dynamic> tags) {
    final a = tags['amenity']    as String? ?? '';
    final s = tags['shop']       as String? ?? '';
    final l = tags['leisure']    as String? ?? '';
    final h = tags['healthcare'] as String? ?? '';
    if (a == 'veterinary' || h == 'veterinarian' || s == 'veterinary') return 'hospital';
    if (a == 'animal_shelter' || a == 'animal_boarding') return 'boarding';
    if (s == 'grooming') return 'grooming';
    if (l == 'dog_park') return 'park';
    return 'store';
  }

  String _fallbackImage(String type) {
    switch (type) {
      case 'hospital':
        return 'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?auto=format&fit=crop&q=80&w=400';
      case 'grooming':
        return 'https://images.unsplash.com/photo-1587300003388-59208cc962cb?auto=format&fit=crop&q=80&w=400';
      case 'boarding':
        return 'https://images.unsplash.com/photo-1548199973-03cce0bbc87b?auto=format&fit=crop&q=80&w=400';
      case 'park':
        return 'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?auto=format&fit=crop&q=80&w=400';
      default:
        return 'https://images.unsplash.com/photo-1583511655857-d19b40a7a54e?auto=format&fit=crop&q=80&w=400';
    }
  }

  double _haversineKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.pow(math.sin(dLng / 2), 2);
    return r * 2 * math.asin(math.sqrt(a.toDouble()));
  }
}
