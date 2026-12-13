class TopicSummary {
  const TopicSummary({
    required this.topicId,
    required this.systemName,
    required this.title,
    required this.seName,
    required this.published,
    required this.includeInFooter,
    required this.includeInTopMenu,
    required this.displayOrder,
    required this.system,
    required this.updatedAt,
  });

  final int topicId;
  final String systemName;
  final String title;
  final String seName;
  final bool published;
  final bool includeInFooter;
  final bool includeInTopMenu;
  final int displayOrder;
  final bool system;
  final DateTime? updatedAt;
}
