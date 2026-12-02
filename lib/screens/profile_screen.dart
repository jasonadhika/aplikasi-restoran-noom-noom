import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import '../models/profile_model.dart';
import '../models/voucher_model.dart';
import '../services/auth_service.dart';
import '../services/voucher_service.dart';
import 'edit_profile_screen.dart';
import 'favorites_screen.dart';
import 'login_screen.dart';
import 'order_history_screen.dart';
import 'help_screen.dart';

class ProfileScreen extends StatelessWidget {
  final UserProfile profile;
  final List<OrderModel> orders;
  final List<Food> favorites;
  final void Function(UserProfile) onProfileChanged;
  final void Function(OrderModel) onDeleteOrder;
  final VoidCallback onClearOrders;
  final void Function(OrderModel) onCancelOrder;
  final void Function(CartItemModel) onAddToCart;
  final bool Function(Food) isFavorite;
  final void Function(Food) onToggleFavorite;

  const ProfileScreen({
    super.key,
    required this.profile,
    required this.orders,
    required this.favorites,
    required this.onProfileChanged,
    required this.onDeleteOrder,
    required this.onClearOrders,
    required this.onCancelOrder,
    required this.onAddToCart,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  // Buka halaman edit profil, lalu simpan hasilnya
  Future<void> openEditProfile(BuildContext context) async {
    final result = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(profile: profile),
      ),
    );
    if (result != null) {
      onProfileChanged(result);
    }
  }

  void openOrderHistory(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderHistoryScreen(
          orders: orders,
          onDeleteOrder: onDeleteOrder,
          onClearOrders: onClearOrders,
          onCancelOrder: onCancelOrder,
        ),
      ),
    );
  }

  void openFavorites(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FavoritesScreen(
          favorites: favorites,
          onAddToCart: onAddToCart,
          isFavorite: isFavorite,
          onToggleFavorite: onToggleFavorite,
        ),
      ),
    );
  }

  // Dialog untuk mengubah alamat tersimpan dengan cepat
  void editAddress(BuildContext context) {
    final controller = TextEditingController(text: profile.address);
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('Alamat Tersimpan'),
              content: TextField(
                controller: controller,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Alamat lengkap pengiriman',
                  errorText: errorText,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final text = controller.text.trim();

                    // Alamat boleh kosong, tetapi jika diisi minimal 10 karakter
                    if (text.isNotEmpty && text.length < 10) {
                      setDialogState(() {
                        errorText =
                        'Alamat terlalu pendek (minimal 10 karakter)';
                      });
                      return;
                    }

                    onProfileChanged(profile.copyWith(address: text));
                    Navigator.pop(ctx);
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget menuTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: kPrimary),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Future<List<VoucherModel>> _loadMyVouchers() async {
    if (profile.myVouchers.isEmpty) return [];
    final List<VoucherModel> result = [];

    // Looping aman untuk whereIn (maks 30 ID per query)
    for (var i = 0; i < profile.myVouchers.length; i += 30) {
      final chunk = profile.myVouchers.sublist(i, i + 30 > profile.myVouchers.length ? profile.myVouchers.length : i + 30);
      final snapshot = await FirebaseFirestore.instance.collection('vouchers')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      result.addAll(snapshot.docs.map((doc) => VoucherModel.fromJson(doc.id, doc.data())));
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 16),
          const Center(
            child: CircleAvatar(
              radius: 50,
              backgroundColor: kPrimary,
              child: Icon(Icons.person, size: 60, color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              profile.name,
              style: const TextStyle(
                color: kTextDark,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              profile.email,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: OutlinedButton.icon(
              onPressed: () => openEditProfile(context),
              icon: const Icon(Icons.edit, size: 18),
              label: const Text('Edit Profil'),
              style: OutlinedButton.styleFrom(
                foregroundColor: kPrimary,
                side: const BorderSide(color: kPrimary),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Noom's Points Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [kPrimary, Color(0xFFD48C6F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: kPrimary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.stars_rounded, color: Colors.white, size: 36),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Noom's Points",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${profile.loyaltyPoints} Poin',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Senilai ${formatRupiah(profile.loyaltyPoints * pointValue)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Menu akun
          Card(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                menuTile(
                  icon: Icons.receipt_long,
                  title: 'Riwayat Pesanan',
                  subtitle: '${orders.length} pesanan',
                  onTap: () => openOrderHistory(context),
                ),
                const Divider(height: 1),
                menuTile(
                  icon: Icons.favorite_border,
                  title: 'Menu Favorit',
                  subtitle: '${favorites.length} menu',
                  onTap: () => openFavorites(context),
                ),
                const Divider(height: 1),
                menuTile(
                  icon: Icons.local_offer,
                  title: 'Voucher Saya',
                  subtitle: '${profile.myVouchers.length} voucher tersedia',
                  onTap: () {
                    showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                        builder: (context) => Container(
                          padding: const EdgeInsets.all(16),
                          height: MediaQuery.of(context).size.height * 0.7,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Voucher Milik Anda', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              const Divider(),
                              Expanded(
                                child: FutureBuilder<List<VoucherModel>>(
                                    future: _loadMyVouchers(),
                                    builder: (context, snapshot) {
                                      if (snapshot.connectionState == ConnectionState.waiting) {
                                        return const Center(child: CircularProgressIndicator());
                                      }
                                      final list = snapshot.data ?? [];
                                      if (list.isEmpty) return const Center(child: Text('Belum ada voucher. Redeem di halaman Checkout.'));

                                      return ListView.builder(
                                        itemCount: list.length,
                                        itemBuilder: (context, index) {
                                          final v = list[index];
                                          return Card(
                                            color: Colors.white,
                                            child: ListTile(
                                              leading: const Icon(Icons.local_offer, color: kPrimary),
                                              title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                              subtitle: Text('Kode: ${v.code}\nSyarat: ${v.terms}', style: const TextStyle(fontSize: 12)),
                                              trailing: Text(v.percent > 0 ? '${v.percent}%' : 'Rp ${v.amount}', style: const TextStyle(fontWeight: FontWeight.bold, color: kSuccess)),
                                            ),
                                          );
                                        },
                                      );
                                    }
                                ),
                              )
                            ],
                          ),
                        )
                    );
                  },
                ),
                const Divider(height: 1),
                menuTile(
                  icon: Icons.location_on,
                  title: 'Alamat Tersimpan',
                  subtitle: profile.address.isEmpty
                      ? 'Belum diisi'
                      : profile.address,
                  onTap: () => editAddress(context),
                ),
                const Divider(height: 1),
                menuTile(
                  icon: Icons.help_outline,
                  title: 'Pusat Bantuan',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const HelpScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Preferensi (Switch)
          Card(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  activeThumbColor: kPrimary,
                  secondary: const Icon(Icons.history, color: kPrimary),
                  title: const Text('Ingat pilihan checkout'),
                  subtitle: const Text(
                    'Isi otomatis tipe, cabang, pembayaran, dan data penerima',
                  ),
                  value: profile.rememberChoices,
                  onChanged: (value) {
                    onProfileChanged(profile.copyWith(rememberChoices: value));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await authService.logout();
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Keluar Akun'),
          ),
        ],
      ),
    );
  }
}
