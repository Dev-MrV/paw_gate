class BreedMatch {
  const BreedMatch({required this.breed, required this.confidence});

  final String breed;
  final double confidence;
}

class BreedScanException implements Exception {
  const BreedScanException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Converts a Stanford Dogs class identifier (e.g. `n02099601-golden_retriever`)
/// into a display name (`Golden Retriever`), matching `dog_model/app.py`.
String formatBreedName(String rawName) {
  final stripped = rawName.trim().replaceFirst(RegExp(r'^n\d+-'), '');
  final spaced = stripped.replaceAll(RegExp(r'[_-]+'), ' ').trim();
  if (spaced.isEmpty) return '';

  return spaced
      .split(RegExp(r'\s+'))
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      })
      .join(' ');
}

List<String> parseBreedLabels(String contents) {
  return [
    for (final line in contents.split(RegExp(r'\r?\n')))
      if (line.trim().isNotEmpty) formatBreedName(line),
  ];
}

List<BreedMatch> topBreedMatches(
  List<double> scores,
  List<String> labels, {
  int topK = 3,
}) {
  if (scores.isEmpty || scores.length != labels.length) {
    throw const FormatException('Model output shape does not match labels.');
  }

  for (final score in scores) {
    if (!score.isFinite) {
      throw const FormatException('Model returned a non-finite score.');
    }
  }

  final indices = List<int>.generate(scores.length, (i) => i)
    ..sort((a, b) => scores[b].compareTo(scores[a]));

  final count = topK < indices.length ? topK : indices.length;
  return [
    for (var i = 0; i < count; i++)
      BreedMatch(
        breed: labels[indices[i]],
        confidence: (scores[indices[i]] * 1000).round() / 10.0,
      ),
  ];
}
