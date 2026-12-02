// ====== MODEL ULASAN PENGGUNA (disimpan di SharedPreferences) ======
// Ini terpisah dari rating API: rating API hanya bawaan data resep,
// sedangkan ulasan ini ditulis oleh pengguna aplikasi noom noom.
class Review {
  final String id;
  final String orderId; // pesanan yang dibeli (ulasan hanya dari pembeli)
  final int foodId;
  final String userName;
  final int rating; // 1 - 5
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    this.orderId = '',
    required this.foodId,
    required this.userName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'foodId': foodId,
      'userName': userName,
      'rating': rating,
      'comment': comment,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as String,
      orderId: json['orderId'] as String? ?? '',
      foodId: json['foodId'] as int,
      userName: json['userName'] as String? ?? 'Pengguna',
      rating: json['rating'] as int? ?? 5,
      comment: json['comment'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
