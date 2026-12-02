// ====== MODEL NOTIFIKASI (disimpan di SharedPreferences) ======
class AppNotification {
  final String id;
  final String orderId;
  final String title;
  final String message;
  final DateTime time;
  bool read;

  AppNotification({
    required this.id,
    required this.orderId,
    required this.title,
    required this.message,
    required this.time,
    this.read = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'title': title,
      'message': message,
      'time': time.toIso8601String(),
      'read': read,
    };
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      orderId: json['orderId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      time: DateTime.parse(json['time'] as String),
      read: json['read'] as bool? ?? false,
    );
  }
}
