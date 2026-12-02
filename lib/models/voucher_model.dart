import 'package:cloud_firestore/cloud_firestore.dart';

class VoucherModel {
  final String id;
  final String name;
  final String code;
  final int amount;
  final int percent;
  final int minSubtotal;
  final int maxDiscount;
  final String terms;
  final bool isActive;

  VoucherModel({
    required this.id, required this.name, required this.code,
    this.amount = 0, this.percent = 0, this.minSubtotal = 0,
    this.maxDiscount = 0, this.terms = '', this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
    'name': name, 'code': code, 'amount': amount, 'percent': percent,
    'minSubtotal': minSubtotal, 'maxDiscount': maxDiscount,
    'terms': terms, 'isActive': isActive,
  };

  factory VoucherModel.fromJson(String id, Map<String, dynamic> json) {
    int parseToInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is double) return val.toInt();
      if (val is String) return int.tryParse(val) ?? 0;
      return 0;
    }

    return VoucherModel(
      id: id,
      name: json['name'] ?? 'Voucher',
      code: json['code'] ?? '',
      amount: parseToInt(json['amount']),
      percent: parseToInt(json['percent']),
      minSubtotal: parseToInt(json['minSubtotal']),
      maxDiscount: parseToInt(json['maxDiscount']),
      terms: json['terms'] ?? '',
      isActive: json['isActive'] ?? true,
    );
  }

  // Perhitungan diskon dengan batas maksimal
  int discountFor(int subtotal) {
    if (subtotal < minSubtotal) return 0;

    int discount = 0;
    if (percent > 0) {
      discount = (subtotal * percent) ~/ 100;

      // Potong jika melebihi batas maksimal (jika maxDiscount diisi)
      if (maxDiscount > 0 && discount > maxDiscount) {
        discount = maxDiscount;
      }
    } else if (amount > 0) {
      discount = amount;
    }

    // Diskon tidak boleh melebihi subtotal belanja
    if (discount > subtotal) discount = subtotal;

    return discount;
  }
}