class UserModel {
  const UserModel({
    required this.uid,
    required this.phoneNumber,
    required this.role,
    this.fullName,
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String phoneNumber;
  final String role;
  final String? fullName;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
    uid: map['uid'] as String? ?? '',
    phoneNumber: map['phoneNumber'] as String? ?? '',
    role: map['role'] as String? ?? 'customer',
    fullName: map['fullName'] as String?,
    photoUrl: map['photoUrl'] as String?,
    createdAt: _date(map['createdAt']),
    updatedAt: _date(map['updatedAt']),
  );

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'phoneNumber': phoneNumber,
    'role': role,
    'fullName': fullName,
    'photoUrl': photoUrl,
    'createdAt': createdAt?.toUtc().toIso8601String(),
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
  };

  static DateTime? _date(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
