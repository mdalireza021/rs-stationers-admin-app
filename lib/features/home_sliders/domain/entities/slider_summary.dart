class SliderSummary {
  const SliderSummary({
    required this.sliderId,
    required this.pictureUrl,
    required this.title,
    required this.linkType,
    required this.displayOrder,
    required this.published,
    required this.startDate,
    required this.endDate,
  });

  final int sliderId;
  final String pictureUrl;
  final String? title;
  final String linkType;
  final int displayOrder;
  final bool published;
  final DateTime? startDate;
  final DateTime? endDate;
}
