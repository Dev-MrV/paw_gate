const goldenRetrieverPhoto = 'assets/scanner-golden-retriever.jpg';

const petPhotos = {
  goldenRetrieverPhoto: 'Golden retriever',
  'assets/avatar-beagle.jpg': 'Beagle',
  'assets/avatar-husky.jpg': 'Siberian husky',
  'assets/avatar-pug.jpg': 'Pug',
};

const _previousPhotos = {
  'photo-1552053831-71594a27632d': goldenRetrieverPhoto,
  'photo-1543466835-00a7907e9de1': 'assets/avatar-beagle.jpg',
  'photo-1537151608828-ea2b117b6b86': 'assets/avatar-husky.jpg',
  'photo-1583337130417-3346a1be7dee': 'assets/avatar-pug.jpg',
};

String resolvePetPhoto(String source) {
  final uri = Uri.tryParse(source);
  if (uri?.host != 'images.unsplash.com') return source;
  return _previousPhotos[uri!.pathSegments.firstOrNull] ?? source;
}
