import 'dart:async';

import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import '../services/storage_service.dart';
import '../widgets/food_image.dart';
import '../widgets/review_dialog.dart';

// Warna label status pesanan
Color statusColor(String status) {
  switch (status) {
    case 'Selesai': return kSuccess;
    case 'Dibatalkan': return Colors.red;
    case 'Terjadwal': return Colors.blueGrey;
    default: return kPrimary;
  }
}

// Label kecil berwarna untuk status pesanan
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  final OrderModel order;
  final void Function(OrderModel) onCancelOrder;

  const OrderDetailScreen({
    super.key,
    required this.order,
    required this.onCancelOrder,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Timer? timer;
  bool reviewed = false;

  @override
  void initState() {
    super.initState();
    // Timer untuk memperbarui status secara berkala (jika ada perubahan)
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  // ===== LOGIKA TIMELINE STATUS =====
  List<String> _getStatusSteps(String orderType) {
    if (orderType == 'delivery') {
      return ['Menunggu Konfirmasi', 'Dikonfirmasi', 'Sedang Disiapkan', 'Dalam Pengiriman', 'Selesai'];
    } else if (orderType == 'takeaway') {
      return ['Menunggu Konfirmasi', 'Dikonfirmasi', 'Sedang Disiapkan', 'Siap Diambil', 'Selesai'];
    } else {
      return ['Menunggu Konfirmasi', 'Dikonfirmasi', 'Sedang Disiapkan', 'Siap Disajikan', 'Selesai'];
    }
  }

  bool _isStepDone(String step, String currentStatus, String orderType) {
    if (currentStatus == 'Dibatalkan') return false;

    final steps = _getStatusSteps(orderType);
    final currentIndex = steps.indexOf(currentStatus);
    final stepIndex = steps.indexOf(step);

    if (currentIndex != -1 && stepIndex != -1) {
      return stepIndex <= currentIndex;
    }
    return false;
  }

  // ===== UI TIMELINE =====
  Widget _buildTimeline(OrderModel order) {
    if (order.status == 'Dibatalkan') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel, color: Colors.red),
            SizedBox(width: 12),
            Text('Pesanan telah dibatalkan.', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    final steps = _getStatusSteps(order.orderType);

    return Column(
      children: List.generate(steps.length, (index) {
        final stepName = steps[index];
        final isDone = _isStepDone(stepName, order.status, order.orderType);
        final isActive = order.status == stepName;
        final color = isDone ? kSuccess : Colors.grey.shade300;
        final icon = isDone ? Icons.check_circle : Icons.radio_button_unchecked;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(icon, color: color, size: 24),
                if (index < steps.length - 1)
                  Container(
                    width: 2,
                    height: 40,
                    color: isDone && _isStepDone(steps[index + 1], order.status, order.orderType)
                        ? kSuccess
                        : Colors.grey.shade300,
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stepName,
                    style: TextStyle(
                      fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                      color: isDone ? kTextDark : Colors.grey,
                    ),
                  ),
                  if (isActive)
                    const Text('Status saat ini', style: TextStyle(fontSize: 12, color: kPrimary)),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  // ===== DIALOG ULASAN =====
  void showReview(OrderModel order, Food food) async {
    final saved = await showReviewDialog(context: context, food: food, orderId: order.id);
    if (saved && mounted) {
      setState(() => reviewed = true);
    }
  }

  Widget buildOrderItem(OrderModel order, CartItemModel item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: FoodImage(food: item.food, width: 60, height: 60),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.food.name, style: const TextStyle(fontWeight: FontWeight.bold, color: kTextDark)),
                Text(item.optionText, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                Text('${item.quantity}x ${formatRupiah(item.unitPrice)}', style: const TextStyle(color: kTextDark, fontSize: 13)),
              ],
            ),
          ),
          Text(formatRupiah(item.total), style: const TextStyle(fontWeight: FontWeight.bold, color: kPrimary)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Detail Pesanan'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kartu Status
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Nomor Pesanan', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      StatusChip(status: order.status),
                    ],
                  ),
                  Text(order.id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: kTextDark)),
                  const SizedBox(height: 4),
                  Text(formatDateTime(order.createdAt), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  const Divider(height: 24),
                  _buildTimeline(order),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Info Pengiriman / Pengambilan
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Informasi Pesanan', style: TextStyle(fontWeight: FontWeight.bold, color: kTextDark)),
                  const SizedBox(height: 8),
                  Text('Tipe: ${order.orderTypeLabel}'),
                  Text('Penerima: ${order.recipientName}'),
                  Text('No. HP: ${order.phone}'),
                  if (order.address.isNotEmpty) Text('Alamat: ${order.address}'),
                  if (order.branch.isNotEmpty) Text('Cabang: ${order.branch}'),
                  if (order.tableNumber.isNotEmpty) Text('No. Meja: ${order.tableNumber}'),
                  if (order.note.isNotEmpty) Text('Catatan: ${order.note}', style: const TextStyle(fontStyle: FontStyle.italic)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Daftar Menu
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rincian Menu', style: TextStyle(fontWeight: FontWeight.bold, color: kTextDark)),
                  const Divider(),
                  ...order.items.map((item) => buildOrderItem(order, item)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Rincian Pembayaran
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  _rowText('Subtotal', formatRupiah(order.subtotal)),
                  if (order.voucherDiscount > 0)
                    _rowText('Voucher (${order.voucherCode})', '-${formatRupiah(order.voucherDiscount)}', color: kSuccess),
                  if (order.pointsDiscount > 0)
                    _rowText('Poin (${order.pointsUsed} poin)', '-${formatRupiah(order.pointsDiscount)}', color: kSuccess),
                  _rowText(order.feeLabel, formatRupiah(order.fee)),
                  const Divider(),
                  _rowText('Total', formatRupiah(order.total), bold: true),
                  const SizedBox(height: 8),
                  _rowText('Metode Pembayaran', order.payment),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Tombol Aksi (Batal / Ulasan)
            if (order.status == 'Selesai') ...[
              const Text('Beri Ulasan', style: TextStyle(fontWeight: FontWeight.bold, color: kTextDark)),
              const SizedBox(height: 8),
              ...order.uniqueFoods.map((food) {
                return Card(
                  color: Colors.white,
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: FoodImage(food: food, width: 40, height: 40),
                    ),
                    title: Text(food.name),
                    trailing: const Text('Beri Ulasan', style: TextStyle(color: kPrimary)),
                    onTap: () => showReview(order, food),
                  ),
                );
              }),
            ] else if (order.canCancel) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Batalkan Pesanan?'),
                        content: const Text('Pesanan yang dibatalkan tidak dapat dikembalikan.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Tidak')),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Ya, Batalkan'),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      widget.onCancelOrder(order);
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Batalkan Pesanan'),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _rowText(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: bold ? kTextDark : Colors.grey, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(color: color ?? (bold ? kPrimary : kTextDark), fontWeight: bold ? FontWeight.bold : FontWeight.w600)),
        ],
      ),
    );
  }
}