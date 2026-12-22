String? editorialImageDataUrl(String? encoded) {
  if (encoded == null || encoded.isEmpty) return null;

  final mime = encoded.startsWith('iVBOR')
      ? 'image/png'
      : encoded.startsWith('UklG')
      ? 'image/webp'
      : 'image/jpeg';

  return 'data:$mime;base64,$encoded';
}
