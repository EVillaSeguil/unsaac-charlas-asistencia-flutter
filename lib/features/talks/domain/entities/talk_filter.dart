/// Criterios de filtrado del catálogo de charlas.
class TalkFilter {
  const TalkFilter({
    this.query = '',
    this.area,
    this.speaker,
    this.date,
  });

  final String query;
  final String? area;
  final String? speaker;
  final DateTime? date;

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      (area != null && area!.isNotEmpty) ||
      (speaker != null && speaker!.isNotEmpty) ||
      date != null;

  TalkFilter copyWith({
    String? query,
    String? area,
    bool clearArea = false,
    String? speaker,
    bool clearSpeaker = false,
    DateTime? date,
    bool clearDate = false,
  }) {
    return TalkFilter(
      query: query ?? this.query,
      area: clearArea ? null : (area ?? this.area),
      speaker: clearSpeaker ? null : (speaker ?? this.speaker),
      date: clearDate ? null : (date ?? this.date),
    );
  }
}
