import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

import 'firebase_options.dart';
import 'models/food_model.dart';
import 'models/notification_model.dart';
import 'models/order_model.dart';
import 'models/profile_model.dart';
import 'models/voucher_model.dart';
import 'screens/home_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/notification_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/voucher_screen.dart';
import 'services/storage_service.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'noom noom',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
        scaffoldBackgroundColor: kBackground,
      ),
      home: const SplashScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int currentIndex = 0;
  String menuCategory = 'All';
  String orderType = 'delivery';
  String? pendingVoucherCode;
  bool isLoading = true;

  final List<CartItemModel> cartItems = [];
  final List<OrderModel> orders = [];
  final List<Food> favorites = [];
  final List<AppNotification> notifications = [];
  UserProfile profile = const UserProfile();

  StreamSubscription? _ordersSubscription;
  bool checkingReviews = false;

  @override
  void initState() {
    super.initState();
    loadSavedData();

    _ordersSubscription = FirebaseFirestore.instance
        .collection('all_orders')
        .where('userId', isEqualTo: authService.userId)
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      final newOrders = snapshot.docs.map((doc) => OrderModel.fromJson(doc.data())).toList();
      newOrders.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      setState(() {
        orders.clear();
        orders.addAll(newOrders);
      });
      checkOrderStatuses();
    });
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    super.dispose();
  }

  // FUNGSI BARU UNTUK REFRESH PROFIL DARI CHECKOUT
  Future<void> refreshProfile() async {
    final cloudData = await authService.getUserProfile();
    if (cloudData != null && mounted) {
      setState(() {
        profile = profile.copyWith(
          myVouchers: List<String>.from(cloudData['myVouchers'] ?? []),
          loyaltyPoints: cloudData['loyaltyPoints'] ?? 0,
        );
      });
    }
  }

  Future<void> loadSavedData() async {
    try {
      final cloudData = await authService.getUserProfile();
      UserProfile savedProfile = const UserProfile();

      if (cloudData != null) {
        savedProfile = UserProfile(
          name: cloudData['username'] ?? 'User',
          email: '${cloudData['username']}@noomnoom.com',
          phone: cloudData['phone'] ?? '',
          address: cloudData['address'] ?? '',
          loyaltyPoints: cloudData['loyaltyPoints'] ?? 0,
          rememberChoices: true,
          myVouchers: List<String>.from(cloudData['myVouchers'] ?? []),
        );
      }

      final savedCart = await StorageService.loadCart();
      final savedFavorites = await StorageService.loadFavorites();
      final savedNotifications = await StorageService.loadNotifications();

      if (!mounted) return;
      setState(() {
        cartItems.addAll(savedCart);
        favorites.addAll(savedFavorites);
        notifications.addAll(savedNotifications);
        profile = savedProfile;
        isLoading = false;
      });

      checkOrderStatuses();
      checkReviewPoints();
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void addToCart(CartItemModel newItem) {
    setState(() {
      final index = cartItems.indexWhere((item) =>
      item.food.id == newItem.food.id && item.size == newItem.size &&
          item.topping == newItem.topping && item.spicy == newItem.spicy);
      if (index >= 0) cartItems[index].quantity += newItem.quantity;
      else cartItems.add(newItem);
    });
    StorageService.saveCart(cartItems);
  }

  void increaseQuantity(CartItemModel item) {
    setState(() => item.quantity++);
    StorageService.saveCart(cartItems);
  }

  void decreaseQuantity(CartItemModel item) {
    setState(() { if (item.quantity > 1) item.quantity--; });
    StorageService.saveCart(cartItems);
  }

  void removeItem(CartItemModel item) {
    setState(() => cartItems.remove(item));
    StorageService.saveCart(cartItems);
  }

  void clearCart() {
    setState(() => cartItems.clear());
    StorageService.saveCart(cartItems);
  }

  void placeOrder(OrderModel order) async {
    try {
      for (var item in order.items) {
        final menuRef = FirebaseFirestore.instance.collection('menus').doc(item.food.id.toString());
        final menuDoc = await menuRef.get();
        if (!menuDoc.exists) throw Exception('Menu ${item.food.name} tidak ditemukan.');

        final currentStock = menuDoc.data()!['stock'] as int;
        if (currentStock < item.quantity) throw Exception('Stok ${item.food.name} tidak cukup.');

        await menuRef.update({
          'stock': currentStock - item.quantity,
          'isAvailable': (currentStock - item.quantity) > 0 ? true : false,
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
      return;
    }

    setState(() {
      orders.insert(0, order);
      cartItems.clear();
      pendingVoucherCode = null;
      orderType = order.orderType;

      if (order.pointsUsed > 0) {
        profile = profile.copyWith(loyaltyPoints: profile.loyaltyPoints - order.pointsUsed);
      }

      if (order.voucherId.isNotEmpty && profile.myVouchers.contains(order.voucherId)) {
        final updatedVouchers = List<String>.from(profile.myVouchers)..remove(order.voucherId);
        profile = profile.copyWith(myVouchers: updatedVouchers);
      }

      addNotification(order, 'Pesanan diterima', 'Pesanan ${order.id} dibuat. Menunggu konfirmasi.');
    });

    StorageService.saveCart(cartItems);
    StorageService.saveOrders(orders);
    StorageService.saveProfile(profile);
    StorageService.saveNotifications(notifications);
  }

  void cancelOrder(OrderModel order) async {
    if (!order.canCancel) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan tidak dapat dibatalkan karena sudah diproses.'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      // 1. KEMBALIKAN STOK
      for (var item in order.items) {
        final menuRef = FirebaseFirestore.instance.collection('menus').doc(item.food.id.toString());
        final menuDoc = await menuRef.get();
        if (menuDoc.exists) {
          final currentStock = menuDoc.data()!['stock'] as int;
          await menuRef.update({
            'stock': currentStock + item.quantity,
            'isAvailable': true,
          });
        }
      }

      // 2. KEMBALIKAN VOUCHER (Jika Ada)
      if (order.voucherId.isNotEmpty) {
        final userRef = FirebaseFirestore.instance.collection('users').doc(authService.userId);
        final userDoc = await userRef.get();
        if (userDoc.exists) {
          final currentVouchers = List<String>.from(userDoc.data()!['myVouchers'] ?? []);
          // Tambahkan kembali jika belum ada (mencegah duplikasi)
          if (!currentVouchers.contains(order.voucherId)) {
            currentVouchers.add(order.voucherId);
            await userRef.update({'myVouchers': currentVouchers});

            // Update state lokal
            setState(() {
              profile = profile.copyWith(myVouchers: currentVouchers);
            });
            await StorageService.saveProfile(profile);
          }
        }
      }

      // 3. KEMBALIKAN POIN (Jika Ada)
      if (order.pointsUsed > 0) {
        profile = profile.copyWith(loyaltyPoints: profile.loyaltyPoints + order.pointsUsed);
        await StorageService.saveProfile(profile);
      }

      // 4. UBAH STATUS PESANAN
      order.cancelled = true;
      order.status = 'Dibatalkan';
      await StorageService.saveOrders([order]);

      setState(() {
        addNotification(order, 'Pesanan Dibatalkan', 'Pesanan ${order.id} berhasil dibatalkan. Stok dan Voucher telah dikembalikan.');
      });
      StorageService.saveNotifications(notifications);

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal membatalkan: $e')),
      );
    }
  }

  void deleteOrder(OrderModel order) async {
    if (order.status != 'Selesai' && order.status != 'Dibatalkan') {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hanya pesanan selesai/batal yang dapat dihapus.'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => orders.remove(order));
    await FirebaseFirestore.instance.collection('all_orders').doc(order.id).delete();
  }

  void clearOrders() async {
    // Filter hanya yang sudah selesai atau batal
    final deletableOrders = orders.where((o) => o.status == 'Selesai' || o.status == 'Dibatalkan').toList();

    if (deletableOrders.isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada pesanan selesai/batal untuk dihapus.'), backgroundColor: Colors.orange),
      );
      return;
    }

    final orderIds = deletableOrders.map((o) => o.id).toList();

    setState(() {
      orders.removeWhere((o) => orderIds.contains(o.id));
    });

    for (String id in orderIds) {
      await FirebaseFirestore.instance.collection('all_orders').doc(id).delete();
    }
  }

  void addNotification(OrderModel order, String title, String message) {
    notifications.insert(0, AppNotification(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      orderId: order.id, title: title, message: message, time: DateTime.now(),
    ));
    if (notifications.length > 50) notifications.removeRange(50, notifications.length);
  }

  void checkOrderStatuses() {
    bool ordersChanged = false;
    bool profileChanged = false;
    String lastMessage = '';

    for (final order in orders) {
      final currentStatus = order.status;
      if (order.lastNotifiedStatus.isEmpty) {
        order.lastNotifiedStatus = currentStatus;
        ordersChanged = true;
        continue;
      }
      if (currentStatus == order.lastNotifiedStatus) continue;

      order.lastNotifiedStatus = currentStatus;
      ordersChanged = true;
      String message = 'Status pesanan ${order.id} berubah menjadi: $currentStatus.';

      if (currentStatus == 'Selesai' && !order.pointsAwarded) {
        order.pointsAwarded = true;
        if (order.pointsEarned > 0) {
          profile = profile.copyWith(loyaltyPoints: profile.loyaltyPoints + order.pointsEarned);
          profileChanged = true;
          message = '$message Kamu dapat +${order.pointsEarned} Noom\'s Points.';
        }
      }
      addNotification(order, 'Update Pesanan', message);
      lastMessage = message;
    }

    if (!ordersChanged) return;
    setState(() {});
    StorageService.saveOrders(orders);
    if (profileChanged) StorageService.saveProfile(profile);
    if (lastMessage.isNotEmpty) showStatusSnackBar(lastMessage);
  }

  Future<void> checkReviewPoints() async {
    if (checkingReviews) return;
    checkingReviews = true;
    bool changed = false;

    for (final order in List<OrderModel>.from(orders)) {
      if (order.reviewPointAwarded || order.status != 'Selesai') continue;
      final reviewed = await StorageService.loadReviewedFoodIds(order.id);
      final allReviewed = order.uniqueFoods.every((food) => reviewed.contains(food.id));
      if (!allReviewed) continue;

      order.reviewPointAwarded = true;
      profile = profile.copyWith(loyaltyPoints: profile.loyaltyPoints + 1);
      addNotification(order, 'Terima kasih atas ulasanmu', 'Semua menu di pesanan ${order.id} sudah diulas. Kamu dapat +1 Poin.');
      changed = true;
    }

    checkingReviews = false;
    if (!changed || !mounted) return;
    setState(() {});
    StorageService.saveOrders(orders);
    StorageService.saveProfile(profile);
  }

  void showStatusSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(
      SnackBar(
        content: Text(message), backgroundColor: kTextDark,
        action: SnackBarAction(label: 'Lihat', textColor: Colors.white, onPressed: openNotifications),
      ),
    );
  }

  int get unreadNotifications => notifications.where((item) => !item.read).length;

  Future<void> openNotifications() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => NotificationScreen(
      notifications: notifications, orders: orders, onClearAll: clearNotifications, onCancelOrder: cancelOrder,
    )));
    if (!mounted) return;
    setState(() { for (final item in notifications) item.read = true; });
    StorageService.saveNotifications(notifications);
  }

  void clearNotifications() {
    setState(() => notifications.clear());
    StorageService.saveNotifications(notifications);
  }

  bool isFavorite(Food food) => favorites.any((item) => item.id == food.id);

  void toggleFavorite(Food food) {
    setState(() {
      if (isFavorite(food)) favorites.removeWhere((item) => item.id == food.id);
      else favorites.add(food);
    });
    StorageService.saveFavorites(favorites);
  }

  void changeProfile(UserProfile newProfile) {
    setState(() => profile = newProfile);
    StorageService.saveProfile(profile);
  }

  bool get hasPreviousOrder => orders.any((order) => !order.cancelled);

  String? useVoucher(VoucherModel voucher) {
    setState(() { pendingVoucherCode = voucher.code; menuCategory = 'All'; currentIndex = 1; });
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(
      SnackBar(content: Text('Voucher ${voucher.code} dipilih.'), backgroundColor: kTextDark),
    );
    return null;
  }

  void openMenuWithCategory(String category) {
    setState(() { menuCategory = category; currentIndex = 1; });
  }

  Widget getPage() {
    switch (currentIndex) {
      case 0: return HomeScreen(
        unreadNotifications: unreadNotifications, onNotificationTap: openNotifications,
        onUseVoucher: useVoucher, onCategoryTap: openMenuWithCategory,
        onAddToCart: addToCart, isFavorite: isFavorite, onToggleFavorite: toggleFavorite,
      );
      case 1: return MenuScreen(
        initialCategory: menuCategory, onAddToCart: addToCart,
        isFavorite: isFavorite, onToggleFavorite: toggleFavorite,
      );
      case 2:
        return VoucherScreen(
          profile: profile,
          onProfileRefresh: refreshProfile,
        );
      case 3: return CartScreen(
        cartItems: cartItems, onIncrease: increaseQuantity, onDecrease: decreaseQuantity,
        onRemove: removeItem, onClearCart: clearCart, onOrderPlaced: placeOrder,
        onCancelOrder: cancelOrder, orderType: orderType, profile: profile,
        hasPreviousOrder: hasPreviousOrder, pendingVoucherCode: pendingVoucherCode,
        onProfileRefresh: refreshProfile, // Diteruskan ke Cart
      );
      default: return ProfileScreen(
        profile: profile, orders: orders, favorites: favorites, onProfileChanged: changeProfile,
        onDeleteOrder: deleteOrder, onClearOrders: clearOrders, onCancelOrder: cancelOrder,
        onAddToCart: addToCart, isFavorite: isFavorite, onToggleFavorite: toggleFavorite,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(backgroundColor: kBackground, body: Center(child: CircularProgressIndicator(color: kPrimary)));

    bool hasItems = cartItems.isNotEmpty;
    int totalPrice = cartItems.fold(0, (sum, item) => sum + item.total);
    int totalQuantity = cartItems.fold(0, (sum, item) => sum + item.quantity);
    bool showFloatingCart = (currentIndex == 0 || currentIndex == 1) && hasItems;

    return Scaffold(
      body: getPage(),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showFloatingCart)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: kPrimary, borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 4))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                        child: const Icon(Icons.shopping_bag, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$totalQuantity item', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          Text(formatRupiah(totalPrice), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ],
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: kPrimary, elevation: 0),
                    onPressed: () => setState(() => currentIndex = 3),
                    child: const Text('Lihat Cart', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          BottomNavigationBar(
            currentIndex: currentIndex,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.white, selectedItemColor: kPrimary, unselectedItemColor: Colors.grey,
            onTap: (index) => setState(() { currentIndex = index; if (index == 1) menuCategory = 'All'; }),
            items: [
              const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              const BottomNavigationBarItem(icon: Icon(Icons.restaurant_menu), label: 'Menu'),
              const BottomNavigationBarItem(icon: Icon(Icons.local_offer), label: 'Voucher'),
              BottomNavigationBarItem(icon: const Icon(Icons.shopping_cart), label: 'Cart (${cartItems.length})'),
              const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        ],
      ),
    );
  }
}