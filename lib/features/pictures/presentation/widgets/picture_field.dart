import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/files/image_upload_field.dart';
import '../../domain/usecases/upload_picture.dart';
import '../providers/pictures_providers.dart';

/// A form field for a `pictureUrl`: uploads through the pictures API and
/// stores the returned 600 px `imageUrl`.
class PictureField extends ConsumerWidget {
  const PictureField({
    super.key,
    required this.url,
    required this.onChanged,
    this.label = 'Picture',
    this.enabled = true,
    this.errorText,
    this.onBusyChanged,
  });

  final String? url;
  final ValueChanged<String?> onChanged;
  final String label;
  final bool enabled;
  final String? errorText;
  final ValueChanged<bool>? onBusyChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ImageUploadField(
    label: label,
    url: url,
    enabled: enabled,
    errorText: errorText,
    onChanged: onChanged,
    onBusyChanged: onBusyChanged,
    upload: (file, onProgress, cancellation) async {
      // Read before the await: the field may be gone when the upload ends.
      final recent = ref.read(recentUploadsProvider.notifier);
      final r = await ref.read(uploadPictureUseCaseProvider)(
        UploadPictureParams(
          file,
          onProgress: onProgress,
          cancellation: cancellation,
        ),
      );
      return switch (r) {
        Ok(:final value) => () {
          recent.add(value);
          return Ok(value.imageUrl);
        }(),
        Err(:final failure) => Err<String>(failure),
      };
    },
  );
}
