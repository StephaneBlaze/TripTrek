import 'package:uuid/uuid.dart';
import 'package:triptrek/features/gear/data/models/gear_item_model.dart';

class PackItemModel {
  final String id;
  final String trekId;
  final String gearItemId;
  int quantity;

  // Champs d'optimisation (post-trek)
  bool? isUsed;
  bool? isUseful;
  bool? keepForNext;
  String optimizationNotes;

  // Données du gear associé (jointure)
  GearItemModel? gearItem;

  PackItemModel({
    String? id,
    required this.trekId,
    required this.gearItemId,
    this.quantity = 1,
    this.isUsed,
    this.isUseful,
    this.keepForNext,
    this.optimizationNotes = '',
    this.gearItem,
  }) : id = id ?? const Uuid().v4();

  factory PackItemModel.fromMap(Map<String, dynamic> map,
          {GearItemModel? gearItem}) =>
      PackItemModel(
        id: map['id'] as String,
        trekId: map['trek_id'] as String,
        gearItemId: map['gear_item_id'] as String,
        quantity: map['quantity'] as int? ?? 1,
        isUsed:
            map['is_used'] != null ? (map['is_used'] as int) == 1 : null,
        isUseful: map['is_useful'] != null
            ? (map['is_useful'] as int) == 1
            : null,
        keepForNext: map['keep_for_next'] != null
            ? (map['keep_for_next'] as int) == 1
            : null,
        optimizationNotes: map['optimization_notes'] as String? ?? '',
        gearItem: gearItem,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'trek_id': trekId,
        'gear_item_id': gearItemId,
        'quantity': quantity,
        'is_used': isUsed == null ? null : (isUsed! ? 1 : 0),
        'is_useful': isUseful == null ? null : (isUseful! ? 1 : 0),
        'keep_for_next':
            keepForNext == null ? null : (keepForNext! ? 1 : 0),
        'optimization_notes': optimizationNotes,
      };

  int get totalWeight => (gearItem?.weight ?? 0) * quantity;
  double get totalPrice => (gearItem?.price ?? 0) * quantity;
}
