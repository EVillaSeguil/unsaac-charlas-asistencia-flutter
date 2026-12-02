/// Entidad de dominio para una charla o conferencia de Ciencias de la Computación.
class TalkEntity {
  const TalkEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.speaker,
    required this.speakerDegree,
    required this.area,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.durationHours,
    required this.location,
    required this.capacity,
    required this.modality,
    required this.isSynced,
    required this.updatedAt,
    required this.source,
  });

  final String id;
  final String title;
  final String description;
  final String speaker;
  final String speakerDegree;
  final String area;
  final DateTime date;
  final String startTime;
  final String endTime;
  final double durationHours;
  final String location;
  final int capacity;
  final String modality;
  final bool isSynced;
  final DateTime updatedAt;
  final String source;

  TalkEntity copyWith({
    String? id,
    String? title,
    String? description,
    String? speaker,
    String? speakerDegree,
    String? area,
    DateTime? date,
    String? startTime,
    String? endTime,
    double? durationHours,
    String? location,
    int? capacity,
    String? modality,
    bool? isSynced,
    DateTime? updatedAt,
    String? source,
  }) {
    return TalkEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      speaker: speaker ?? this.speaker,
      speakerDegree: speakerDegree ?? this.speakerDegree,
      area: area ?? this.area,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationHours: durationHours ?? this.durationHours,
      location: location ?? this.location,
      capacity: capacity ?? this.capacity,
      modality: modality ?? this.modality,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
      source: source ?? this.source,
    );
  }
}
