import 'package:uuid/uuid.dart';

enum AccommodationType { camping, bivouac, refuge }

extension AccommodationTypeExt on AccommodationType {
  String get label => switch (this) {
        AccommodationType.camping => 'Camping',
        AccommodationType.bivouac => 'Bivouac',
        AccommodationType.refuge => 'Refuge',
      };

  static AccommodationType fromString(String s) =>
      AccommodationType.values.firstWhere((e) => e.name == s,
          orElse: () => AccommodationType.bivouac);
}

class EntryPhoto {
  final String id;
  final String entryId;
  final String imagePath;
  final String caption;
  final int sortOrder;

  EntryPhoto({
    String? id,
    required this.entryId,
    required this.imagePath,
    this.caption = '',
    this.sortOrder = 0,
  }) : id = id ?? const Uuid().v4();

  factory EntryPhoto.fromMap(Map<String, dynamic> map) => EntryPhoto(
        id: map['id'] as String,
        entryId: map['entry_id'] as String,
        imagePath: map['image_path'] as String,
        caption: map['caption'] as String? ?? '',
        sortOrder: map['sort_order'] as int? ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'entry_id': entryId,
        'image_path': imagePath,
        'caption': caption,
        'sort_order': sortOrder,
      };
}

class EntryModel {
  final String id;
  final String trekId;
  final DateTime date;
  final String startLocation;
  final String endLocation;
  final double distance;
  final double dailyCost;
  final String weather;
  final String villages;
  final bool hasWater;
  final String? waterDesc;
  final bool hasResupply;
  final String? resupplyDesc;
  final AccommodationType accommodationType;
  final String? accommodationName;
  final double? accommodationPrice;
  final String? accommodationDesc;
  final String notes;
  final double dPlus;
  final double dMinus;
  final double altMin;
  final double altMax;
  final String? gpxContent;
  final List<EntryPhoto> photos;

  EntryModel({
    String? id,
    required this.trekId,
    required this.date,
    this.startLocation = '',
    this.endLocation = '',
    this.distance = 0,
    this.dailyCost = 0,
    this.weather = '',
    this.villages = '',
    this.hasWater = false,
    this.waterDesc,
    this.hasResupply = false,
    this.resupplyDesc,
    this.accommodationType = AccommodationType.bivouac,
    this.accommodationName,
    this.accommodationPrice,
    this.accommodationDesc,
    this.notes = '',
    this.dPlus = 0,
    this.dMinus = 0,
    this.altMin = 0,
    this.altMax = 0,
    this.gpxContent,
    this.photos = const [],
  }) : id = id ?? const Uuid().v4();

  factory EntryModel.fromMap(Map<String, dynamic> map,
          {List<EntryPhoto> photos = const []}) =>
      EntryModel(
        id: map['id'] as String,
        trekId: map['trek_id'] as String,
        date: DateTime.parse(map['date'] as String),
        startLocation: map['start_location'] as String? ?? '',
        endLocation: map['end_location'] as String? ?? '',
        distance: (map['distance'] as num?)?.toDouble() ?? 0,
        dailyCost: (map['daily_cost'] as num?)?.toDouble() ?? 0,
        weather: map['weather'] as String? ?? '',
        villages: map['villages'] as String? ?? '',
        hasWater: (map['has_water'] as int? ?? 0) == 1,
        waterDesc: map['water_desc'] as String?,
        hasResupply: (map['has_resupply'] as int? ?? 0) == 1,
        resupplyDesc: map['resupply_desc'] as String?,
        accommodationType: AccommodationTypeExt.fromString(
            map['accommodation_type'] as String? ?? 'bivouac'),
        accommodationName: map['accommodation_name'] as String?,
        accommodationPrice:
            (map['accommodation_price'] as num?)?.toDouble(),
        accommodationDesc: map['accommodation_desc'] as String?,
        notes: map['notes'] as String? ?? '',
        dPlus: (map['d_plus'] as num?)?.toDouble() ?? 0,
        dMinus: (map['d_minus'] as num?)?.toDouble() ?? 0,
        altMin: (map['alt_min'] as num?)?.toDouble() ?? 0,
        altMax: (map['alt_max'] as num?)?.toDouble() ?? 0,
        gpxContent: map['gpx_content'] as String?,
        photos: photos,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'trek_id': trekId,
        'date': date.toIso8601String(),
        'start_location': startLocation,
        'end_location': endLocation,
        'distance': distance,
        'daily_cost': dailyCost,
        'weather': weather,
        'villages': villages,
        'has_water': hasWater ? 1 : 0,
        'water_desc': waterDesc,
        'has_resupply': hasResupply ? 1 : 0,
        'resupply_desc': resupplyDesc,
        'accommodation_type': accommodationType.name,
        'accommodation_name': accommodationName,
        'accommodation_price': accommodationPrice,
        'accommodation_desc': accommodationDesc,
        'notes': notes,
        'd_plus': dPlus,
        'd_minus': dMinus,
        'alt_min': altMin,
        'alt_max': altMax,
        'gpx_content': gpxContent,
      };

  EntryModel copyWith({
    DateTime? date,
    String? startLocation,
    String? endLocation,
    double? distance,
    double? dailyCost,
    String? weather,
    String? villages,
    bool? hasWater,
    String? waterDesc,
    bool? hasResupply,
    String? resupplyDesc,
    AccommodationType? accommodationType,
    String? accommodationName,
    double? accommodationPrice,
    String? accommodationDesc,
    String? notes,
    double? dPlus,
    double? dMinus,
    double? altMin,
    double? altMax,
    String? gpxContent,
    List<EntryPhoto>? photos,
  }) =>
      EntryModel(
        id: id,
        trekId: trekId,
        date: date ?? this.date,
        startLocation: startLocation ?? this.startLocation,
        endLocation: endLocation ?? this.endLocation,
        distance: distance ?? this.distance,
        dailyCost: dailyCost ?? this.dailyCost,
        weather: weather ?? this.weather,
        villages: villages ?? this.villages,
        hasWater: hasWater ?? this.hasWater,
        waterDesc: waterDesc ?? this.waterDesc,
        hasResupply: hasResupply ?? this.hasResupply,
        resupplyDesc: resupplyDesc ?? this.resupplyDesc,
        accommodationType: accommodationType ?? this.accommodationType,
        accommodationName: accommodationName ?? this.accommodationName,
        accommodationPrice: accommodationPrice ?? this.accommodationPrice,
        accommodationDesc: accommodationDesc ?? this.accommodationDesc,
        notes: notes ?? this.notes,
        dPlus: dPlus ?? this.dPlus,
        dMinus: dMinus ?? this.dMinus,
        altMin: altMin ?? this.altMin,
        altMax: altMax ?? this.altMax,
        gpxContent: gpxContent ?? this.gpxContent,
        photos: photos ?? this.photos,
      );
}
