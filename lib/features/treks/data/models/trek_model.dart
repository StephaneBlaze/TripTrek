import 'package:uuid/uuid.dart';

enum DifficultyLevel { easy, moderate, hard, extreme }

enum TrekStatus { active, completed, archived }

extension DifficultyLevelExt on DifficultyLevel {
  String get label => switch (this) {
        DifficultyLevel.easy => 'Facile',
        DifficultyLevel.moderate => 'Modéré',
        DifficultyLevel.hard => 'Difficile',
        DifficultyLevel.extreme => 'Extrême',
      };

  static DifficultyLevel fromString(String s) =>
      DifficultyLevel.values.firstWhere((e) => e.name == s,
          orElse: () => DifficultyLevel.moderate);
}

extension TrekStatusExt on TrekStatus {
  String get label => switch (this) {
        TrekStatus.active => 'Actif',
        TrekStatus.completed => 'Terminé',
        TrekStatus.archived => 'Archivé',
      };

  static TrekStatus fromString(String s) => TrekStatus.values
      .firstWhere((e) => e.name == s, orElse: () => TrekStatus.active);
}

class TrekModel {
  final String id;
  final String title;
  final String region;
  final String country;
  final DateTime startDate;
  final DateTime? endDate;
  final int estimatedDuration;
  final DifficultyLevel difficulty;
  final TrekStatus status;
  final String? coverImagePath;
  final String description;
  final DateTime? completedAt;

  // Statistiques calculées depuis les journées (non stockées en DB)
  double totalDistance;
  double totalCost;
  double dPlusCumul;
  double dMinusCumul;
  int entryCount;

  TrekModel({
    String? id,
    required this.title,
    this.region = '',
    this.country = '',
    required this.startDate,
    this.endDate,
    this.estimatedDuration = 1,
    this.difficulty = DifficultyLevel.moderate,
    this.status = TrekStatus.active,
    this.coverImagePath,
    this.description = '',
    this.completedAt,
    this.totalDistance = 0,
    this.totalCost = 0,
    this.dPlusCumul = 0,
    this.dMinusCumul = 0,
    this.entryCount = 0,
  }) : id = id ?? const Uuid().v4();

  factory TrekModel.fromMap(Map<String, dynamic> map) => TrekModel(
        id: map['id'] as String,
        title: map['title'] as String,
        region: map['region'] as String? ?? '',
        country: map['country'] as String? ?? '',
        startDate: DateTime.parse(map['start_date'] as String),
        endDate: map['end_date'] != null
            ? DateTime.parse(map['end_date'] as String)
            : null,
        estimatedDuration: map['estimated_duration'] as int? ?? 1,
        difficulty: DifficultyLevelExt.fromString(
            map['difficulty'] as String? ?? 'moderate'),
        status:
            TrekStatusExt.fromString(map['status'] as String? ?? 'active'),
        coverImagePath: map['cover_image_path'] as String?,
        description: map['description'] as String? ?? '',
        completedAt: map['completed_at'] != null
            ? DateTime.parse(map['completed_at'] as String)
            : null,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'region': region,
        'country': country,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'estimated_duration': estimatedDuration,
        'difficulty': difficulty.name,
        'status': status.name,
        'cover_image_path': coverImagePath,
        'description': description,
        'completed_at': completedAt?.toIso8601String(),
      };

  TrekModel copyWith({
    String? title,
    String? region,
    String? country,
    DateTime? startDate,
    DateTime? endDate,
    int? estimatedDuration,
    DifficultyLevel? difficulty,
    TrekStatus? status,
    String? coverImagePath,
    String? description,
    DateTime? completedAt,
  }) =>
      TrekModel(
        id: id,
        title: title ?? this.title,
        region: region ?? this.region,
        country: country ?? this.country,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        estimatedDuration: estimatedDuration ?? this.estimatedDuration,
        difficulty: difficulty ?? this.difficulty,
        status: status ?? this.status,
        coverImagePath: coverImagePath ?? this.coverImagePath,
        description: description ?? this.description,
        completedAt: completedAt ?? this.completedAt,
        totalDistance: totalDistance,
        totalCost: totalCost,
        dPlusCumul: dPlusCumul,
        dMinusCumul: dMinusCumul,
        entryCount: entryCount,
      );
}
