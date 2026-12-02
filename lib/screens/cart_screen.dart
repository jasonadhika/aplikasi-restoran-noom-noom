import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import '../models/profile_model.dart';
import '../widgets/cart_item.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  final List<CartItemModel> cartItems;
  final void Function(CartItemModel) onIncrease;
  final void Function(CartItemModel) onDecrease;
  final void Function(CartItemModel) onRemove;
  final VoidCallback onClearCart;
  final void Function(OrderModel) onOrderPlaced;
  final void Function(OrderModel) onCancelOrder;
  final String orderType;
  final UserProfile profile;
  final bool hasPreviousOrder;
  final String? pendingVoucherCode;
  final Future<void> Function() onProfileRefresh; // <-- TAMBAHAN

  const CartScreen({
    super.key,
    required this.cartItems,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
    required this.onClearCart,
    required this.onOrderPlaced,
    required this.onCancelOrder,
    required this.profile,
    required this.onProfileRefresh, // <-- TAMBAHAN
    this.hasPreviousOrder = false,
    this.pendingVoucherCode,
    this.orderType = 'delivery',
  });

  int get subtotal => cartItems.fold<int>(0, (sum, item) => sum + item.total);

  int get fee {
    if (cartItems.isEmpty) return 0;
    if (orderType == 'delivery') return deliveryFee;
    if (orderType == 'takeaway') return takeawayCharge;
    return 0;
  }

  int get total => subtotal + fee;

  String get feeLabel {
    if (orderType == 'delivery') return 'Delivery Fee';
    if (orderType == 'takeaway') return 'Takeaway Charge';
    return 'Service Charge';
  }

  Widget summaryRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: bold ? kTextDark : Colors.grey, fontWeight: bold ? FontWeight.bold : FontWeight.normal, fontSize: bold ? 18 : 14)),
          Text(value, style: TextStyle(color: bold ? kPrimary : kTextDark, fontWeight: bold ? FontWeight.bold : FontWeight.w600, fontSize: bold ? 18 : 14)),
        ],
      ),
    );
  }

  void confirmClearCart(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Kosongkan keranjang?'),
        content: const Text('Semua makanan di keranjang akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); onClearCart(); },
            child: const Text('Kosongkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Keranjang Pesanan', style: TextStyle(color: kTextDark, fontSize: 24, fontWeight: FontWeight.bold)),
                ),
                if (cartItems.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => confirmClearCart(context),
                    icon: const Icon(Icons.delete_sweep, size: 20),
                    label: const Text('Kosongkan'),
                    style: TextButton.styleFrom(foregroundColor: kPrimary),
                  ),
              ],
            ),
          ),
          Expanded(
            child: cartItems.isEmpty
                ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('Keranjang masih kosong', style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: cartItems.length,
              itemBuilder: (context, index) {
                final item = cartItems[index];
                return CartItem(
                  item: item,
                  onIncrease: () => onIncrease(item),
                  onDecrease: () => onDecrease(item),
                  onRemove: () => onRemove(item),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
            ),
            child: Column(
              children: [
                summaryRow('Subtotal', formatRupiah(subtotal)),
                summaryRow(feeLabel, formatRupiah(fee)),
                const Divider(),
                summaryRow('Total', formatRupiah(total), bold: true),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: cartItems.isEmpty
                        ? null
                        : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => CheckoutScreen(
                            cartItems: List<CartItemModel>.from(cartItems),
                            subtotal: subtotal,
                            orderType: orderType,
                            profile: profile,
                            onOrderPlaced: onOrderPlaced,
                            onCancelOrder: onCancelOrder,
                            hasPreviousOrder: hasPreviousOrder,
                            initialVoucherCode: pendingVoucherCode,
                            onProfileRefresh: onProfileRefresh, // <-- DITERUSKAN
                          ),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text('Checkout', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}