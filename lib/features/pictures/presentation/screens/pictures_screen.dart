import 'package:flutter/material.dart';

import '../../../../core/ui/widgets.dart';

/// Picture upload (`POST /admin/pictures`, multipart) arrives with the product
/// and slider editors, which are the screens that use it.
class PicturesScreen extends StatelessWidget {
  const PicturesScreen({super.key});

  @override
  Widget build(BuildContext context) => const EmptyState(
    message:
        'Pictures are uploaded from the product, category and slider editors.',
    icon: Icons.photo_library_outlined,
  );
}
