import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/data/pet_photos.dart';
import '../../../core/theme/app_theme.dart';
import '../data/breed_classifier.dart';

class BreedScannerScreen extends StatefulWidget {
  const BreedScannerScreen({super.key, this.classifier, this.onBack});

  final BreedClassifier? classifier;
  final VoidCallback? onBack;

  @override
  State<BreedScannerScreen> createState() => _BreedScannerScreenState();
}

class _BreedScannerScreenState extends State<BreedScannerScreen> {
  final _picker = ImagePicker();
  late final bool _ownsClassifier = widget.classifier == null;
  late final BreedClassifier _classifier =
      widget.classifier ?? createBreedClassifier();

  Uint8List? _photo;
  String _filename = 'dog-photo.jpg';
  bool _busy = false;
  String? _error;
  List<BreedMatch> _matches = [];

  bool get _cameraAvailable =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void dispose() {
    if (_ownsClassifier) {
      _classifier.dispose();
    }
    super.dispose();
  }

  Future<void> _choosePhoto({ImageSource? source}) async {
    setState(() => _busy = true);
    try {
      Uint8List bytes;
      String filename;
      if (source == null) {
        final data = await rootBundle.load(goldenRetrieverPhoto);
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        filename = 'golden-retriever.jpg';
      } else {
        final file = await _picker.pickImage(
          source: source,
          maxWidth: 1200,
          maxHeight: 1200,
          imageQuality: 90,
        );
        if (file == null) return;
        bytes = await file.readAsBytes();
        filename = file.name;
      }
      if (mounted) await _scan(bytes, filename);
    } on Exception {
      if (mounted) {
        setState(() {
          _matches = [];
          _error = 'Could not open the photo. Choose another image.';
        });
      }
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  Future<void> _scan(Uint8List bytes, String filename) async {
    setState(() {
      _photo = bytes;
      _filename = filename;
      _busy = true;
      _error = null;
      _matches = [];
    });

    try {
      final matches = await _classifier.classify(bytes, filename: filename);
      if (!mounted) return;
      if (matches.isEmpty) {
        throw const FormatException('Missing breed results');
      }
      setState(() => _matches = matches);
    } on BreedScanException catch (error) {
      if (mounted) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The scan failed. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: widget.onBack != null
          ? AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: AppTheme.primaryCharcoal),
                tooltip: 'Back',
                onPressed: widget.onBack,
              ),
              title: Text(
                'AI Breed Scanner',
                style: AppTheme.headingStyle(fontSize: 18),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1.0),
                child: Container(color: AppTheme.borderGray, height: 1.0),
              ),
            )
          : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 980),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Dog breed scanner',
                      style: text.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Use a clear, well-lit photo of one dog to see the closest breed matches.',
                      style: text.bodyLarge,
                    ),
                    const SizedBox(height: 24),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final preview = _buildPreview();
                        final details = _buildDetails(context);
                        if (constraints.maxWidth < 690) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              preview,
                              const SizedBox(height: 16),
                              details,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: preview),
                            const SizedBox(width: 24),
                            Expanded(flex: 4, child: details),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    final photo = _photo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: ColoredBox(
          color: const Color(0xFFDFEAE4),
          child: photo == null
              ? Image.asset(
                  goldenRetrieverPhoto,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.2),
                  semanticLabel: 'Example photo of a golden retriever',
                )
              : Image.memory(
                  photo,
                  fit: BoxFit.contain,
                  semanticLabel: 'Photo selected for scanning',
                  errorBuilder: (_, _, _) => const Center(
                    child: Icon(Icons.broken_image_outlined, size: 40),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildDetails(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Scan a photo', style: text.titleLarge),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                disabledBackgroundColor: AppTheme.borderGray,
                disabledForegroundColor: AppTheme.primaryCharcoal,
              ),
              onPressed: _busy
                  ? null
                  : () => _choosePhoto(source: ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose photo'),
            ),
            if (_cameraAvailable) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
                onPressed: _busy
                    ? null
                    : () => _choosePhoto(source: ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Take photo'),
              ),
            ],
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
              onPressed: _busy ? null : () => _choosePhoto(),
              child: const Text('Try the example photo'),
            ),
            if (_busy) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(semanticsLabel: 'Scan in progress'),
              const SizedBox(height: 8),
              Semantics(liveRegion: true, child: const Text('Analyzing photo')),
            ],
            if (_error case final message?) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
              if (_photo case final bytes?)
                TextButton(
                  onPressed: _busy ? null : () => _scan(bytes, _filename),
                  child: const Text('Retry scan'),
                ),
            ],
            if (_matches.isNotEmpty) ...[
              const Divider(height: 24),
              Semantics(
                liveRegion: true,
                child: Text('Breed matches', style: text.titleMedium),
              ),
              const SizedBox(height: 12),
              for (final match in _matches) ...[
                Row(
                  children: [
                    Expanded(child: Text(match.breed, style: text.bodyLarge)),
                    const SizedBox(width: 12),
                    Text('${match.confidence.toStringAsFixed(1)}%'),
                  ],
                ),
                const SizedBox(height: 5),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: (match.confidence / 100).clamp(0.0, 1.0),
                    color: AppTheme.brandTeal,
                    backgroundColor: const Color(0xFFE3EEEB),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const Text(
                'Scores compare the breeds the model knows. Mixed breeds and photos without a dog can still produce a match.',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
