import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'breed_classifier.dart';
import 'breed_classifier_http.dart';

const String _modelAssetPath = 'assets/model/dog_breed_detector.tflite';
const String _labelsAssetPath = 'assets/model/classes.txt';
const int _inputSize = 224;

BreedClassifier createPlatformBreedClassifier() {
  const apiUrl = String.fromEnvironment('BREED_API_URL');
  // Use on-device TFLite for mobile builds unless an explicit backend URL was configured.
  if (apiUrl.isEmpty && (Platform.isAndroid || Platform.isIOS)) {
    return _TfliteBreedClassifier();
  }
  return BreedClassifierHttp();
}

class _TfliteBreedClassifier implements BreedClassifier {
  Interpreter? _interpreter;
  IsolateInterpreter? _isolateInterpreter;
  List<String>? _labels;
  Future<void>? _initFuture;
  bool _disposed = false;

  Future<void> _ensureInitialized() {
    if (_disposed) {
      return Future.error(
        const BreedScanException('The scanner was closed. Please try again.'),
      );
    }
    return _initFuture ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      final labelsFuture = rootBundle.loadString(_labelsAssetPath);
      final options = InterpreterOptions()..threads = 4;
      final interpreter = await Interpreter.fromAsset(
        _modelAssetPath,
        options: options,
      );
      final labels = parseBreedLabels(await labelsFuture);
      final inputShape = interpreter.getInputTensors().first.shape;
      final outputShape = interpreter.getOutputTensors().first.shape;
      if (inputShape.length != 4 ||
          inputShape[1] != _inputSize ||
          inputShape[2] != _inputSize ||
          inputShape[3] != 3 ||
          outputShape.length != 2 ||
          outputShape[1] != labels.length) {
        interpreter.close();
        throw const FormatException('Model input or output shape mismatch.');
      }

      final isolateInterpreter = await IsolateInterpreter.create(
        address: interpreter.address,
      );

      if (_disposed) {
        await isolateInterpreter.close();
        interpreter.close();
        return;
      }

      _interpreter = interpreter;
      _isolateInterpreter = isolateInterpreter;
      _labels = labels;
    } catch (e) {
      _initFuture = null;
      rethrow;
    }
  }

  @override
  Future<List<BreedMatch>> classify(
    Uint8List imageBytes, {
    required String filename,
  }) async {
    try {
      await _ensureInitialized();
      final isolateInterpreter = _isolateInterpreter;
      final labels = _labels;
      if (isolateInterpreter == null || labels == null) {
        throw const BreedScanException(
          'The breed model is unavailable. Try again shortly.',
        );
      }

      final inputBytes = await Isolate.run(() => _prepareInputBytes(imageBytes));
      final output = [List<double>.filled(labels.length, 0.0)];
      await isolateInterpreter.run(inputBytes, output);
      return topBreedMatches(output.first, labels, topK: 3);
    } on BreedScanException {
      rethrow;
    } catch (_) {
      throw const BreedScanException('The scan failed. Please try again.');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    final isolateInterpreter = _isolateInterpreter;
    final interpreter = _interpreter;
    _isolateInterpreter = null;
    _interpreter = null;
    if (isolateInterpreter != null) {
      unawaited(isolateInterpreter.close().whenComplete(() {
        interpreter?.close();
      }));
    } else {
      interpreter?.close();
    }
  }
}

Uint8List _prepareInputBytes(Uint8List encodedBytes) {
  final img.Image? decoded;
  try {
    decoded = img.decodeImage(encodedBytes);
  } on Exception {
    throw const BreedScanException(
      'Choose a valid photo in JPEG or PNG format.',
    );
  }
  if (decoded == null) {
    throw const BreedScanException(
      'Choose a valid photo in JPEG or PNG format.',
    );
  }

  final oriented = img.bakeOrientation(decoded);
  final rgb =
      (oriented.format == img.Format.uint8 && oriented.numChannels == 3)
      ? oriented
      : oriented.convert(format: img.Format.uint8, numChannels: 3);
  final resized = (rgb.width == _inputSize && rgb.height == _inputSize)
      ? rgb
      : img.copyResize(
          rgb,
          width: _inputSize,
          height: _inputSize,
          interpolation: img.Interpolation.linear,
        );

  final floats = Float32List(_inputSize * _inputSize * 3);
  var offset = 0;
  for (var y = 0; y < _inputSize; y++) {
    for (var x = 0; x < _inputSize; x++) {
      final pixel = resized.getPixel(x, y);
      floats[offset++] = pixel.r.toDouble();
      floats[offset++] = pixel.g.toDouble();
      floats[offset++] = pixel.b.toDouble();
    }
  }
  return floats.buffer.asUint8List();
}
