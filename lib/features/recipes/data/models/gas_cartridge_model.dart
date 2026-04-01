import 'package:uuid/uuid.dart';

enum GasCartridgeType { ml100, ml230, ml450 }

extension GasCartridgeTypeExt on GasCartridgeType {
  String get label => switch (this) {
        GasCartridgeType.ml100 => '100 ml',
        GasCartridgeType.ml230 => '230 ml',
        GasCartridgeType.ml450 => '450 ml',
      };

  int get totalMinutes => switch (this) {
        GasCartridgeType.ml100 => 39,
        GasCartridgeType.ml230 => 90,
        GasCartridgeType.ml450 => 174,
      };

  static GasCartridgeType fromString(String s) =>
      GasCartridgeType.values.firstWhere(
        (e) => e.name == s,
        orElse: () => GasCartridgeType.ml230,
      );
}

class GasCartridgeModel {
  final String id;
  final String trekId;
  GasCartridgeType type;
  int totalMinutes;
  int usedMinutes;
  bool isActive;
  final DateTime createdAt;

  GasCartridgeModel({
    String? id,
    required this.trekId,
    this.type = GasCartridgeType.ml230,
    int? totalMinutes,
    this.usedMinutes = 0,
    this.isActive = true,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        totalMinutes = totalMinutes ?? GasCartridgeType.ml230.totalMinutes,
        createdAt = createdAt ?? DateTime.now();

  factory GasCartridgeModel.fromMap(Map<String, dynamic> map) =>
      GasCartridgeModel(
        id: map['id'] as String,
        trekId: map['trek_id'] as String,
        type: GasCartridgeTypeExt.fromString(map['type'] as String? ?? 'ml230'),
        totalMinutes: map['total_minutes'] as int? ?? 90,
        usedMinutes: map['used_minutes'] as int? ?? 0,
        isActive: (map['is_active'] as int? ?? 1) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'trek_id': trekId,
        'type': type.name,
        'total_minutes': totalMinutes,
        'used_minutes': usedMinutes,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  int get remainingMinutes => totalMinutes - usedMinutes;
  double get usagePercent =>
      totalMinutes > 0 ? usedMinutes / totalMinutes : 0;
  bool get isLow => usagePercent >= 0.8;
}
