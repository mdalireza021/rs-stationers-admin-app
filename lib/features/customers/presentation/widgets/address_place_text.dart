import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../directory/presentation/providers/directory_providers.dart';

/// "City, District" of an address, named from the directory. Falls back to
/// the ids when the names cannot be read (no directory access, unpublished).
class AddressPlaceText extends ConsumerWidget {
  const AddressPlaceText({
    super.key,
    required this.districtId,
    required this.cityId,
    this.style,
  });
  final int? districtId;
  final int? cityId;
  final TextStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = districtId;
    if (d == null) return const SizedBox.shrink();
    final districts = ref.watch(publishedDistrictsProvider).valueOrNull;
    final district = districts
        ?.where((x) => x.districtId == d)
        .map((x) => x.name)
        .firstOrNull;
    final c = cityId;
    final city = c == null
        ? null
        : ref
                  .watch(publishedCitiesProvider(d))
                  .valueOrNull
                  ?.where((x) => x.cityId == c)
                  .map((x) => x.name)
                  .firstOrNull ??
              'City #$c';
    return Text([?city, district ?? 'District #$d'].join(', '), style: style);
  }
}
