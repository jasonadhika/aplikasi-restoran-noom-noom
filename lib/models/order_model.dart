import 'food_model.dart';

String formatDateTime(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];
  final day = date.day.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day ${months[date.month - 1]} ${date.year}, $hour:$minute';
}

class OrderModel {
  final String id;
  final DateTime createdAt;
  final List<CartItemModel> items;
  final int subtotal;
  final int fee;
  final String feeLabel;
  final int total;

  // Field Voucher
  final String voucherId;
  final String voucherCode;
  final int voucherDiscount;

  final int pointsUsed;
  final int pointsDiscount;
  final int pointsEarned;
  bool pointsAwarded;
  bool reviewPointAwarded;

  String status;
  String lastNotifiedStatus;

  final String orderType;
  final String payment;
  final String recipientName;
  final String phone;
  final String address;
  final String branch;
  final String tableNumber;
  final DateTime? scheduledAt;
  final bool needCutlery;
  final String note;
  bool cancelled;

  OrderModel({
    required this.id,
    required this.createdAt,
    required this.items,
    required this.subtotal,
    required this.fee,
    required this.feeLabel,
    required this.total,
    this.voucherId = '',
    this.voucherCode = '',
    this.voucherDiscount = 0,
    this.pointsUsed = 0,
    this.pointsDiscount = 0,
    this.pointsEarned = 0,
    this.pointsAwarded = false,
    this.reviewPointAwarded = false,
    this.status = 'Menunggu Konfirmasi',
    this.lastNotifiedStatus = '',
    required this.orderType,
    required this.payment,
    required this.recipientName,
    required this.phone,
    this.address = '',
    this.branch = '',
    this.tableNumber = '',
    this.scheduledAt,
    this.needCutlery = false,
    this.note = '',
    this.cancelled = false,
  });

  static String makeId(DateTime time) {
    final number = time.millisecondsSinceEpoch % 1000000;
    return 'NN-${number.toString().padLeft(6, '0')}';
  }

  String get orderTypeLabel {
    switch (orderType) {
      case 'dine-in': return 'Dine-In';
      case 'takeaway': return 'Takeaway';
      default: return 'Delivery';
    }
  }

  List<Food> get uniqueFoods {
    final result = <Food>[];
    for (final item in items) {
      if (!result.any((food) => food.id == item.food.id)) {
        result.add(item.food);
      }
    }
    return result;
  }

  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);

  bool get canCancel => status == 'Menunggu Konfirmasi' || status == 'Dikonfirmasi';

  // 1. Menyimpan ke Firebase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
      'subtotal': subtotal,
      'fee': fee,
      'feeLabel': feeLabel,
      'total': total,

      'voucherId': voucherId,
      'voucherCode': voucherCode,

      'voucherDiscount': voucherDiscount,
      'pointsUsed': pointsUsed,
      'pointsDiscount': pointsDiscount,
      'pointsEarned': pointsEarned,
      'pointsAwarded': pointsAwarded,
      'reviewPointAwarded': reviewPointAwarded,
      'status': status,
      'lastNotifiedStatus': lastNotifiedStatus,
      'orderType': orderType,
      'payment': payment,
      'recipientName': recipientName,
      'phone': phone,
      'address': address,
      'branch': branch,
      'tableNumber': tableNumber,
      'scheduledAt': scheduledAt?.toIso8601String(),
      'needCutlery': needCutlery,
      'note': note,
      'cancelled': cancelled,
    };
  }

  // 2. Membaca dari Firebase
  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final scheduled = json['scheduledAt'] as String?;
    return OrderModel(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      items: (json['items'] as List)
          .map((e) => CartItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      subtotal: json['subtotal'] as int,
      fee: json['fee'] as int,
      feeLabel: json['feeLabel'] as String,
      total: json['total'] as int,

      // Pastikan dua baris ini ada (dengan nilai default kosong jika data lama):
      voucherId: json['voucherId'] as String? ?? '',
      voucherCode: json['voucherCode'] as String? ?? '',

      voucherDiscount: json['voucherDiscount'] as int? ?? 0,
      pointsUsed: json['pointsUsed'] as int? ?? 0,
      pointsDiscount: json['pointsDiscount'] as int? ?? 0,
      pointsEarned: json['pointsEarned'] as int? ?? 0,
      pointsAwarded: json['pointsAwarded'] as bool? ?? true,
      reviewPointAwarded: json['reviewPointAwarded'] as bool? ?? true,
      status: json['status'] as String? ?? 'Selesai',
      lastNotifiedStatus: json['lastNotifiedStatus'] as String? ?? '',
      orderType: json['orderType'] as String,
      payment: json['payment'] as String,
      recipientName: json['recipientName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
      branch: json['branch'] as String? ?? '',
      tableNumber: json['tableNumber'] as String? ?? '',
      scheduledAt: scheduled == null ? null : DateTime.parse(scheduled),
      needCutlery: json['needCutlery'] as bool? ?? false,
      note: json['note'] as String? ?? '',
      cancelled: json['cancelled'] as bool? ?? false,
    );
  }
}