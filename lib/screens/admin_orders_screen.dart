import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';

class AdminOrdersScreen extends StatefulWidget {
  final String branch;
  final Function(String) onBranchChanged;
  const AdminOrdersScreen({super.key, required this.branch, required this.onBranchChanged});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  int _lastOrderCount = 0;

  // 1. ALUR STATUS BERJENJANG
  List<String> _getAllowedNextStatuses(String currentStatus, String orderType) {
    if (currentStatus == 'Menunggu Konfirmasi') return ['Dikonfirmasi'];
    if (currentStatus == 'Dikonfirmasi') return ['Sedang Disiapkan'];
    if (currentStatus == 'Sedang Disiapkan') {
      if (orderType == 'delivery') return ['Dalam Pengiriman'];
      if (orderType == 'takeaway') return ['Siap Diambil'];
      return ['Siap Disajikan'];
    }
    if (currentStatus == 'Dalam Pengiriman' || currentStatus == 'Siap Diambil' || currentStatus == 'Siap Disajikan') {
      return ['Selesai'];
    }
    return [];
  }

  Future<void> _updateStatus(String orderId, String newStatus) async {
    try {
      if (newStatus == 'Dibatalkan') {
        final doc = await FirebaseFirestore.instance.collection('all_orders').doc(orderId).get();
        final orderData = doc.data()!;
        final order = OrderModel.fromJson(orderData);
        final userId = orderData['userId']; // Ambil ID User

        // 1. Kembalikan Stok
        for (var item in order.items) {
          final menuRef = FirebaseFirestore.instance.collection('menus').doc(item.food.id.toString());
          final menuDoc = await menuRef.get();
          if (menuDoc.exists) {
            await menuRef.update({
              'stock': (menuDoc.data()!['stock'] as int) + item.quantity,
              'isAvailable': true,
            });
          }
        }

        // 2. Kembalikan Voucher ke User
        if (order.voucherId.isNotEmpty && userId != null) {
          final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
          final userDoc = await userRef.get();
          if (userDoc.exists) {
            final currentVouchers = List<String>.from(userDoc.data()!['myVouchers'] ?? []);
            if (!currentVouchers.contains(order.voucherId)) {
              currentVouchers.add(order.voucherId);
              await userRef.update({'myVouchers': currentVouchers});
            }
          }
        }

        // 3. Kembalikan Poin
        if (order.pointsUsed > 0 && userId != null) {
          final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
          final userDoc = await userRef.get();
          if (userDoc.exists) {
            final currentPoints = userDoc.data()!['loyaltyPoints'] as int? ?? 0;
            await userRef.update({'loyaltyPoints': currentPoints + order.pointsUsed});
          }
        }
      }

      // Update Status ke Dibatalkan
      await FirebaseFirestore.instance.collection('all_orders').doc(orderId).update({'status': newStatus});
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Status diubah ke $newStatus')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  Color _statusColor(String status) {
    if (status == 'Selesai') return kSuccess;
    if (status == 'Dibatalkan') return Colors.red;
    if (status == 'Menunggu Konfirmasi') return Colors.orange;
    return Colors.blue;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('all_orders').where('branch', isEqualTo: widget.branch).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text('Belum ada pesanan di cabang ini.'));

        final allOrders = snapshot.data!.docs.map((doc) => OrderModel.fromJson(doc.data() as Map<String, dynamic>)).toList();
        allOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        // 2. NOTIFIKASI DAPUR
        final activeOrders = allOrders.where((o) => o.status != 'Selesai' && o.status != 'Dibatalkan').toList();
        if (activeOrders.length > _lastOrderCount && _lastOrderCount != 0) {
          SystemSound.play(SystemSoundType.alert);
          HapticFeedback.vibrate();
        }
        _lastOrderCount = activeOrders.length;

        final completedOrders = allOrders.where((o) => o.status == 'Selesai' || o.status == 'Dibatalkan').toList();

        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              const TabBar(labelColor: kPrimary, indicatorColor: kPrimary, tabs: [
                Tab(text: 'Pesanan Aktif'), Tab(text: 'Selesai / Batal'),
              ]),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildOrderList(activeOrders),
                    _buildOrderList(completedOrders),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOrderList(List<OrderModel> orders) {
    if (orders.isEmpty) return const Center(child: Text('Tidak ada pesanan.'));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          color: Colors.white, margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('ID: ${order.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: _statusColor(order.status).withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                      child: Text(order.status, style: TextStyle(color: _statusColor(order.status), fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
                const Divider(),
                const Text('Pesanan:', style: TextStyle(fontWeight: FontWeight.bold, color: kTextDark)),
                ...order.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${item.quantity}x ${item.food.name}', style: const TextStyle(color: Colors.black87)),
                        Text(item.optionText, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  );
                }).toList(),
                const SizedBox(height: 8),
                Text('Total: ${formatRupiah(order.total)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kPrimary)),
                const SizedBox(height: 8),
                Text('Penerima: ${order.recipientName}'),
                Text('No. HP: ${order.phone}'),
                Text('Tipe: ${order.orderTypeLabel}'),
                if (order.orderType == 'delivery' && order.address.isNotEmpty)
                  Text('Alamat: ${order.address}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                if (order.orderType != 'delivery') ...[
                  Text('Cabang: ${order.branch}'),
                  if (order.orderType == 'dine-in') Text('No. Meja: ${order.tableNumber}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                ],
                if (order.note.isNotEmpty) Text('Catatan: ${order.note}', style: const TextStyle(fontStyle: FontStyle.italic)),
                Text('Sendok/Garpu: ${order.needCutlery ? "Ya" : "Tidak"}'),
                const SizedBox(height: 12),
                if (order.status != 'Selesai' && order.status != 'Dibatalkan')
                  Row(
                    children: [
                      const Text('Ubah Status: ', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButton<String>(
                          value: order.status,
                          isExpanded: true,
                          items: [
                            order.status, // Status saat ini
                            ..._getAllowedNextStatuses(order.status, order.orderType),
                            'Dibatalkan'
                          ].toSet().map((status) => DropdownMenuItem(value: status, child: Text(status))).toList(),
                          onChanged: (val) {
                            if (val != null && val != order.status) {
                              if (val == 'Dibatalkan') {
                                showDialog(context: context, builder: (c) => AlertDialog(
                                    title: const Text('Batalkan Pesanan?'),
                                    content: const Text('Stok akan dikembalikan ke menu.'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Tidak')),
                                      ElevatedButton(onPressed: () { Navigator.pop(c); _updateStatus(order.id, val); }, child: const Text('Ya, Batalkan')),
                                    ]
                                ));
                              } else {
                                _updateStatus(order.id, val);
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  )
              ],
            ),
          ),
        );
      },
    );
  }
}