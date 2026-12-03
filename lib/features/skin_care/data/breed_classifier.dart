import 'dart:typed_data';

import 'breed_classifier_web.dart'
    if (dart.library.ffi) 'breed_classifier_native.dart'
    as impl;
import 'breed_match.dart';

export 'breed_match.dart';

abstract interface class BreedClassifier {
  Future<List<BreedMatch>> classify(
    Uint8List imageBytes, {
    required String filename,
  });

  void dispose();
}

BreedClassifier createBreedClassifier() => impl.createPlatformBreedClassifier();
