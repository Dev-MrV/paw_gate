import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'breed_classifier.dart';

class BreedClassifierHttp implements BreedClassifier {
  BreedClassifierHttp({String? apiUrlOverride})
    : _apiUrl = apiUrlOverride ?? _envApiUrl;

  static const _envApiUrl = String.fromEnvironment('BREED_API_URL');

  final String _apiUrl;

  Uri get _endpoint {
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final base = _apiUrl.isNotEmpty
        ? _apiUrl.replaceFirst(RegExp(r'/+$'), '')
        : android
        ? 'http://10.0.2.2:8000'
        : 'http://localhost:8000';
    return Uri.parse('$base/predict');
  }

  @override
  Future<List<BreedMatch>> classify(
    Uint8List imageBytes, {
    required String filename,
  }) async {
    final client = http.Client();
    try {
      final request = http.MultipartRequest('POST', _endpoint)
        ..files.add(
          http.MultipartFile.fromBytes('file', imageBytes, filename: filename),
        );
      final response = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        throw BreedScanException(switch (response.statusCode) {
          400 => 'Choose a valid photo in JPEG or PNG format.',
          503 => 'The breed model is unavailable. Try again shortly.',
          _ => 'The scan failed. Please try again.',
        });
      }

      final result = jsonDecode(response.body) as Map<String, dynamic>;
      final matches = [
        for (final item in result['matches'] as List<dynamic>? ?? [result])
          BreedMatch(
            breed: item['breed'] as String,
            confidence: (item['confidence'] as num).toDouble(),
          ),
      ];
      if (matches.isEmpty) {
        throw const FormatException('Missing breed results');
      }
      return matches;
    } on TimeoutException {
      throw const BreedScanException('The scan timed out. Please try again.');
    } on http.ClientException {
      throw const BreedScanException(
        'Could not reach the scanner service. Check that it is running and try again.',
      );
    } on BreedScanException {
      rethrow;
    } catch (_) {
      throw const BreedScanException('The scan failed. Please try again.');
    } finally {
      client.close();
    }
  }

  @override
  void dispose() {}
}
