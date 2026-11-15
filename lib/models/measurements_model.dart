class MeasurementsModel {
  const MeasurementsModel({
    required this.id,
    required this.userId,
    required this.values,
    this.unit = 'cm',
    this.bodyShape = 'slim',
    this.skinTone = 3,
    this.heightCm,
    this.createdAt,
  });

  final String id;
  final String userId;
  final Map<String, double> values;
  final String unit;
  final String bodyShape;
  final int skinTone;
  final double? heightCm;
  final DateTime? createdAt;

  factory MeasurementsModel.fromMap(Map<String, dynamic> map) {
    final raw = Map<String, dynamic>.from(map['values'] as Map? ?? {});
    return MeasurementsModel(
      id: map['id'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      values: raw.map((key, value) => MapEntry(key, (value as num).toDouble())),
      unit: map['unit'] as String? ?? 'cm',
      bodyShape: map['bodyShape'] as String? ?? 'slim',
      skinTone: (map['skinTone'] as num?)?.toInt() ?? 3,
      heightCm: (map['heightCm'] as num?)?.toDouble(),
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'values': values,
    'unit': unit,
    'bodyShape': bodyShape,
    'skinTone': skinTone,
    'heightCm': heightCm,
    'createdAt': createdAt?.toUtc().toIso8601String(),
  };
}
