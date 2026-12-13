/// A picture stored by the API, with its three sizes.
class UploadedPicture {
  const UploadedPicture({
    required this.publicId,
    required this.imageUrl,
    required this.thumbImageUrl,
    required this.fullSizeImageUrl,
    required this.width,
    required this.height,
    required this.contentType,
    required this.size,
  });

  final String publicId;

  /// At most 600 × 600; the URL to store as a category or brand `pictureUrl`.
  final String imageUrl;

  /// At most 150 × 150, for lists.
  final String thumbImageUrl;
  final String fullSizeImageUrl;
  final int width, height, size;
  final String contentType;
}
