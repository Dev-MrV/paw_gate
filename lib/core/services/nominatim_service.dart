import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../models/search_result.dart';

/// Service layer for all Nominatim API interactions.
/// Completely free — no API key required.
/// Uses OSM Nominatim for forward and reverse geocoding.
class NominatimService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org';
  static const Duration _timeout = Duration(seconds: 12);

  /// Required by Nominatim's usage policy: identify your app via User-Agent.
  static const Map<String, String> _headers = {
    'User-Agent': 'PawsGate/1.0 (com.pawsgate.app)',
    'Accept': 'application/json',
  };

  /// Search for places by query string.
  /// Returns a list of [SearchResult] ordered by relevance.
  Future<List<SearchResult>> searchPlaces(String query, {int limit = 8}) async {
    if (query.trim().isEmpty) return [];

    try {
      final uri = Uri.parse('$_baseUrl/search').replace(queryParameters: {
        'q': query.trim(),
        'format': 'jsonv2',
        'limit': limit.toString(),
        'addressdetails': '1',
      });

      final response = await http
          .get(uri, headers: _headers)
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw Exception('Nominatim returned ${response.statusCode}');
      }

      final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => SearchResult.fromJson(e as Map<String, dynamic>))
          .toList();
    } on SocketException {
      throw const NominatimException('No internet connection.');
    } on TimeoutException {
      throw const NominatimException('Search timed out. Please retry.');
    } on FormatException {
      throw const NominatimException('Invalid response from server.');
    }
  }

  /// Reverse geocode: coordinates → human-readable address.
  Future<ReverseGeocodeResult?> reverseGeocode(double lat, double lon) async {
    try {
      final uri = Uri.parse('$_baseUrl/reverse').replace(queryParameters: {
        'lat': lat.toStringAsFixed(6),
        'lon': lon.toStringAsFixed(6),
        'format': 'jsonv2',
        'addressdetails': '1',
      });

      final response = await http
          .get(uri, headers: _headers)
          .timeout(_timeout);

      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data.containsKey('error')) return null;

      return ReverseGeocodeResult.fromJson(data, lat, lon);
    } catch (_) {
      return null;
    }
  }

  /// Search for pet services near a coordinate using Nominatim.
  /// Uses structured query for better accuracy.
  Future<List<SearchResult>> searchNearby(String category, double lat, double lon, {int limit = 10}) async {
    // Build a natural-language query that Nominatim understands
    final query = '$category near ${lat.toStringAsFixed(4)},${lon.toStringAsFixed(4)}';
    return searchPlaces(query, limit: limit);
  }
}

/// Typed exception for Nominatim service errors.
class NominatimException implements Exception {
  final String message;
  const NominatimException(this.message);

  @override
  String toString() => 'NominatimException: $message';
}
