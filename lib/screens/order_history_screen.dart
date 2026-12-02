import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import 'order_detail_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  final List<OrderModel> orders;
  final void Function(OrderModel) onDeleteOrder;
  final VoidCallback onClearOrders;
  final void Function(OrderModel) onCancelOrder;

  const OrderHistoryScreen({
    super.key,
    required this.orders,
    required this.onDeleteOrder,
    required this.onClearOrders,
    required this.onCancelOrder,
  });

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  // Konfirmasi sebelum menghapus semua riwayat
  void confirmClearAll() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus semua riwayat?'),
          content: const Text(
            'Seluruh riwayat pesanan akan dihapus dan tidak bisa dikembalikan.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onClearOrders();
                setState(() {});
              },
              child: const Text('Hapus Semua'),
            ),
          ],
        );
      },
    );
  }

  // Konfirmasi sebelum menghapus satu pesanan
  void confirmDelete(OrderModel order) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Hapus pesanan ini?'),
          content: Text('Pesanan ${order.id} akan dihapus dari riwayat.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                widget.onDeleteOrder(order);
                setState(() {});
              },
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }

  Widget buildOrderCard(OrderModel order) {
    // Ringkasan nama makanan, contoh: "2x Cheese Burger, 1x Iced Latte"
    final summary =
    order.items.map((e) => '${e.quantity}x ${e.food.name}').join(', ');

    return Card(
      color: Colors.white,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderDetailScreen(
                order: order,
                onCancelOrder: widget.onCancelOrder,
              ),
            ),
          );
          // perbarui status setelah kembali dari halaman detail
          if (mounted) setState(() {});
        },
        // Tekan lama untuk menghapus satu pesanan
        onLongPress: () => confirmDelete(order),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.id,
                      style: const TextStyle(
                        color: kTextDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${formatDateTime(order.createdAt)} • ${order.orderTypeLabel}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Text(
                summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: kTextDark),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatRupiah(order.total),
                      style: const TextStyle(
                        color: kPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus pesanan',
                    icon: const Icon(Icons.delete_outline, color: Colors.grey),
                    onPressed: () => confirmDelete(order),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = widget.orders;

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Riwayat Pesanan'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        actions: [
          if (orders.isNotEmpty)
            IconButton(
              tooltip: 'Hapus semua riwayat',
              icon: const Icon(Icons.delete_sweep),
              onPressed: confirmClearAll,
            ),
        ],
      ),
      body: orders.isEmpty
          ? const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long, size: 80, color: Colors.grey),
            SizedBox(height: 8),
            Text(
              'Belum ada riwayat pesanan',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (context, index) => buildOrderCard(orders[index]),
      ),
    );
  }
}
