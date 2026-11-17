class StyleModel {
  const StyleModel({
    required this.id,
    required this.name,
    required this.category,
    this.description = '',
    this.imageUrl = '',
    this.frontPngByBodyShape = const {},
    this.availableColors = const [],
    this.availableFabrics = const [],
    this.startingPrice = 0,
    this.isTrending = false,
    this.isActive = true,
    this.sizeLabel = '',
    this.sizeUnit = 'cm',
    this.sizeMeasurements = const {},
    this.ownerUid = '',
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final String imageUrl;
  final Map<String, String> frontPngByBodyShape;
  final List<String> availableColors;
  final List<String> availableFabrics;
  final num startingPrice;
  final bool isTrending;
  final bool isActive;
  final String sizeLabel;
  final String sizeUnit;
  final Map<String, double> sizeMeasurements;
  final String ownerUid;

  factory StyleModel.fromMap(Map<String, dynamic> map) => StyleModel(
    id: map['id'] as String? ?? '',
    name: map['name'] as String? ?? '',
    category: map['category'] as String? ?? '',
    description: map['description'] as String? ?? '',
    imageUrl: map['imageUrl'] as String? ?? '',
    frontPngByBodyShape: Map<String, String>.from(map['frontPngByBodyShape'] as Map? ?? {}),
    availableColors: List<String>.from(map['availableColors'] as List? ?? const []),
    availableFabrics: List<String>.from(map['availableFabrics'] as List? ?? const []),
    startingPrice: map['startingPrice'] as num? ?? 0,
    isTrending: map['isTrending'] as bool? ?? false,
    isActive: map['isActive'] as bool? ?? true,
    sizeLabel: map['sizeLabel'] as String? ?? '',
    sizeUnit: map['unit'] as String? ?? map['sizeUnit'] as String? ?? 'cm',
    sizeMeasurements: Map<String, dynamic>.from(map['sizeMeasurements'] as Map? ?? {}).map((k,v) => MapEntry(k, (v as num).toDouble())),
    ownerUid: map['ownerUid'] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    'name': name, 'category': category, 'description': description,
    'imageUrl': imageUrl, 'frontPngByBodyShape': frontPngByBodyShape,
    'availableColors': availableColors, 'availableFabrics': availableFabrics,
    'startingPrice': startingPrice, 'isTrending': isTrending, 'isActive': isActive,
    'sizeLabel': sizeLabel, 'sizeUnit': sizeUnit, 'sizeMeasurements': sizeMeasurements, 'ownerUid': ownerUid,
  };
}
