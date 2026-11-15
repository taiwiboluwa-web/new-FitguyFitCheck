class OrderModel {
  const OrderModel({
    required this.id,
    required this.customerId,
    required this.tailorId,
    required this.styleId,
    required this.appointmentDate,
    required this.measurementsSnapshot,
    required this.tailoringPrice,
    required this.serviceFee,
    required this.deliveryFee,
    required this.totalPrice,
    this.depositAmount = 0,
    this.status = 'pending_payment',
    this.paystackReference,
    this.createdAt,
  });

  final String id, customerId, tailorId, styleId, status;
  final DateTime appointmentDate;
  final Map<String, dynamic> measurementsSnapshot;
  final int tailoringPrice, serviceFee, deliveryFee, totalPrice, depositAmount;
  final String? paystackReference;
  final DateTime? createdAt;

  factory OrderModel.fromMap(Map<String, dynamic> map) => OrderModel(
    id: map['id'] as String? ?? '',
    customerId: map['customerId'] as String? ?? '',
    tailorId: map['tailorId'] as String? ?? '',
    styleId: map['styleId'] as String? ?? '',
    appointmentDate: DateTime.tryParse(map['appointmentDate'] as String? ?? '') ?? DateTime.now(),
    measurementsSnapshot: Map<String, dynamic>.from(map['measurementsSnapshot'] as Map? ?? {}),
    tailoringPrice: (map['tailoringPrice'] as num?)?.toInt() ?? 0,
    serviceFee: (map['serviceFee'] as num?)?.toInt() ?? 1500,
    deliveryFee: (map['deliveryFee'] as num?)?.toInt() ?? 2000,
    totalPrice: (map['totalPrice'] as num?)?.toInt() ?? 0,
    depositAmount: (map['depositAmount'] as num?)?.toInt() ?? 0,
    status: map['status'] as String? ?? 'pending_payment',
    paystackReference: map['paystackReference'] as String?,
    createdAt: DateTime.tryParse(map['createdAt'] as String? ?? ''),
  );

  Map<String, dynamic> toMap() => {
    'customerId': customerId, 'tailorId': tailorId, 'styleId': styleId,
    'appointmentDate': appointmentDate.toUtc().toIso8601String(),
    'measurementsSnapshot': measurementsSnapshot,
    'tailoringPrice': tailoringPrice, 'serviceFee': serviceFee,
    'deliveryFee': deliveryFee, 'totalPrice': totalPrice,
    'depositAmount': depositAmount, 'status': status,
    'paystackReference': paystackReference,
    'createdAt': createdAt?.toUtc().toIso8601String(),
  };
}
