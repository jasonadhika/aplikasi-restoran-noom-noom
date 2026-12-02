import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/notification_model.dart';
import '../models/order_model.dart';
import 'order_detail_screen.dart';

class NotificationScreen extends StatefulWidget {
  final List<AppNotification> notifications;
  final List<OrderModel> orders;
  final VoidCallback onClearAll;
  final void Function(OrderModel) onCancelOrder;

  const NotificationScreen({
    super.key,
    required this.notifications,
    required this.orders,
    required this.onClearAll,
    required this.onCancelOrder,
  });

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  // Konfirmasi sebelum menghapus semua notifikasi
  void confirmClearAll() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus semua notifikasi?'),
          content: const Text('Semua notifikasi akan dihapus.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onClearAll();
                setState(() {});
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  // Buka detail pesanan dari notifikasi (jika pesanan masih ada di riwayat)
  void openOrder(AppNotification item) {
    final matches = widget.orders.where((order) => order.id == item.orderId);
    if (matches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan sudah dihapus dari riwayat')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailScreen(
          order: matches.first,
          onCancelOrder: widget.onCancelOrder,
        ),
      ),
    );
  }

  Widget buildNotificationCard(AppNotification item) {
    return Card(
      color: item.read ? Colors.white : const Color(0xFFFFF3E8),
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: () => openOrder(item),
        leading: CircleAvatar(
          backgroundColor: kPrimary.withValues(alpha: 0.12),
          child: const Icon(Icons.receipt_long, color: kPrimary),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            color: kTextDark,
            fontWeight: item.read ? FontWeight.w600 : FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.message, style: const TextStyle(color: kTextDark)),
              const SizedBox(height: 4),
              Text(
                formatDateTime(item.time),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        trailing: item.read
            ? null
            : const Icon(Icons.circle, color: kPrimary, size: 10),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.notifications;

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Notifikasi'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        actions: [
          if (list.isNotEmpty)
            IconButton(
              tooltip: 'Hapus semua notifikasi',
              icon: const Icon(Icons.delete_sweep),
              onPressed: confirmClearAll,
            ),
        ],
      ),
      body: list.isEmpty
          ? const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none, size: 80, color: Colors.grey),
            SizedBox(height: 8),
            Text(
              'Belum ada notifikasi',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, index) =>
            buildNotificationCard(list[index]),
      ),
    );
  }
}
