import '../../domain/entities/uploaded_picture.dart';

UploadedPicture uploadedPictureFromJson(Map<String, dynamic> j) =>
    UploadedPicture(
      publicId: j['publicId'] as String? ?? '',
      imageUrl: j['imageUrl'] as String? ?? '',
      thumbImageUrl: j['thumbImageUrl'] as String? ?? '',
      fullSizeImageUrl: j['fullSizeImageUrl'] as String? ?? '',
      width: (j['width'] as num?)?.toInt() ?? 0,
      height: (j['height'] as num?)?.toInt() ?? 0,
      contentType: j['contentType'] as String? ?? '',
      size: (j['size'] as num?)?.toInt() ?? 0,
    );
