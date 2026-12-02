import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/talk_entity.dart';

class TalkModel extends TalkEntity {
  const TalkModel({
    required super.id,
    required super.title,
    required super.description,
    required super.speaker,
    required super.speakerDegree,
    required super.area,
    required super.date,
    required super.startTime,
    required super.endTime,
    required super.durationHours,
    required super.location,
    required super.capacity,
    required super.modality,
    required super.isSynced,
    required super.updatedAt,
    required super.source,
  });

  factory TalkModel.fromEntity(TalkEntity entity) {
    return TalkModel(
      id: entity.id,
      title: entity.title,
      description: entity.description,
      speaker: entity.speaker,
      speakerDegree: entity.speakerDegree,
      area: entity.area,
      date: entity.date,
      startTime: entity.startTime,
      endTime: entity.endTime,
      durationHours: entity.durationHours,
      location: entity.location,
      capacity: entity.capacity,
      modality: entity.modality,
      isSynced: entity.isSynced,
      updatedAt: entity.updatedAt,
      source: entity.source,
    );
  }

  factory TalkModel.fromDbMap(Map<String, dynamic> map) {
    return TalkModel(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      speaker: map['speaker'] as String,
      speakerDegree: map['speaker_degree'] as String,
      area: map['area'] as String,
      date: DateTime.parse(map['date'] as String),
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String,
      durationHours: (map['duration_hours'] as num).toDouble(),
      location: map['location'] as String,
      capacity: (map['capacity'] as num).toInt(),
      modality: map['modality'] as String,
      isSynced: (map['is_synced'] as num).toInt() == 1,
      updatedAt: DateTime.parse(map['updated_at'] as String),
      source: map['source'] as String,
    );
  }

  factory TalkModel.fromJson(Map<String, dynamic> json) {
    return TalkModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: (json['description'] ?? '').toString(),
      speaker: json['speaker'] as String,
      speakerDegree: (json['speaker_degree'] ?? 'Ponente Invitado').toString(),
      area: json['area'] as String,
      date: DateTime.parse(json['date'] as String),
      startTime: (json['start_time'] ?? '10:00').toString(),
      endTime: (json['end_time'] ?? '12:00').toString(),
      durationHours: (json['duration_hours'] as num?)?.toDouble() ?? 2.0,
      location: (json['location'] ?? 'Paraninfo Universitario UNSAAC').toString(),
      capacity: (json['capacity'] as num?)?.toInt() ?? 100,
      modality: (json['modality'] ?? 'Presencial').toString(),
      isSynced: true,
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString()) ??
          DateTime.now(),
      source: (json['source'] ?? 'rest_api').toString(),
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'speaker': speaker,
      'speaker_degree': speakerDegree,
      'area': area,
      'date': DateFormatter.toIsoDate(date),
      'start_time': startTime,
      'end_time': endTime,
      'duration_hours': durationHours,
      'location': location,
      'capacity': capacity,
      'modality': modality,
      'is_synced': isSynced ? 1 : 0,
      'updated_at': updatedAt.toIso8601String(),
      'source': source,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'speaker': speaker,
      'speaker_degree': speakerDegree,
      'area': area,
      'date': DateFormatter.toIsoDate(date),
      'start_time': startTime,
      'end_time': endTime,
      'duration_hours': durationHours,
      'location': location,
      'capacity': capacity,
      'modality': modality,
      'updated_at': updatedAt.toIso8601String(),
      'source': source,
    };
  }
}
