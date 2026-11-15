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
  );

  Map<String, dynamic> toMap() => {
    'name': name, 'category': category, 'description': description,
    'imageUrl': imageUrl, 'frontPngByBodyShape': frontPngByBodyShape,
    'availableColors': availableColors, 'availableFabrics': availableFabrics,
    'startingPrice': startingPrice, 'isTrending': isTrending, 'isActive': isActive,
  };
}
