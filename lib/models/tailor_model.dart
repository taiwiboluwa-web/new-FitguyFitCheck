class TailorModel {
  const TailorModel({
    required this.id,
    required this.name,
    this.phone = '',
    this.photoUrl = '',
    this.location = '',
    this.specialties = const [],
    this.rating = 0,
    this.priceRange = '',
    this.deliveryTime = '5-7 days',
    this.isVerified = false,
    this.isActive = true,
    this.portfolio = const [],
  });

  final String id, name, phone, photoUrl, location, priceRange, deliveryTime;
  final List<String> specialties, portfolio;
  final double rating;
  final bool isVerified, isActive;

  factory TailorModel.fromMap(Map<String, dynamic> map) => TailorModel(
    id: map['id'] as String? ?? '',
    name: map['name'] as String? ?? '',
    phone: map['phone'] as String? ?? '',
    photoUrl: map['photoUrl'] as String? ?? '',
    location: map['location'] as String? ?? '',
    specialties: List<String>.from(map['specialties'] as List? ?? const []),
    rating: (map['rating'] as num?)?.toDouble() ?? 0,
    priceRange: map['priceRange'] as String? ?? '',
    deliveryTime: map['deliveryTime'] as String? ?? '5-7 days',
    isVerified: map['isVerified'] as bool? ?? false,
    isActive: map['isActive'] as bool? ?? true,
    portfolio: List<String>.from(map['portfolio'] as List? ?? const []),
  );

  Map<String, dynamic> toMap() => {
    'name': name, 'phone': phone, 'photoUrl': photoUrl, 'location': location,
    'specialties': specialties, 'rating': rating, 'priceRange': priceRange,
    'deliveryTime': deliveryTime, 'isVerified': isVerified,
    'isActive': isActive, 'portfolio': portfolio,
  };
}
