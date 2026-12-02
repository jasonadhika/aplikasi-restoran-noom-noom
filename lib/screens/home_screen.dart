import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/voucher_model.dart';
import '../services/menu_repository.dart';
import '../widgets/category_card.dart';
import '../widgets/food_actions.dart';
import '../widgets/food_card.dart';
import 'admin_login_screen.dart';

class HomeScreen extends StatefulWidget {
  final int unreadNotifications;
  final VoidCallback onNotificationTap;
  final String? Function(VoucherModel) onUseVoucher;
  final void Function(String) onCategoryTap;
  final void Function(CartItemModel) onAddToCart;
  final bool Function(Food) isFavorite;
  final void Function(Food) onToggleFavorite;

  const HomeScreen({
    super.key,
    required this.unreadNotifications,
    required this.onNotificationTap,
    required this.onUseVoucher,
    required this.onCategoryTap,
    required this.onAddToCart,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Food> popularFoods = [];
  bool isLoading = true;
  final PageController _promoController = PageController(viewportFraction: 0.92);
  int _promoPage = 0;

  final List<Map<String, dynamic>> promos = [
    {
      'title': 'LUNCH ANTI RIBET',
      'subtitle': 'HARGA IRIT!',
      'description': 'Mulai dari Rp 50.000',
      'image': 'assets/images/banner.png',
      'colors': [const Color(0xFFD8A066), const Color(0xFF4A2E1B)],
    },
    {
      'title': 'Cheesy Blast!',
      'subtitle': 'Bring on the Cheese',
      'description': 'Nikmatnya keju premium',
      'image': 'assets/images/banner2.png',
      'colors': [const Color(0xFFE8C393), const Color(0xFF3D2314)],
    },
    {
      'title': 'Segarkan Harimu!',
      'subtitle': 'Minuman Spesial',
      'description': 'Es segar pelepas dahaga',
      'image': 'assets/images/banner3.png',
      'colors': [const Color(0xFFC99B7A), const Color(0xFF2E1A10)],
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadPopularFoods();
  }

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  Future<void> _loadPopularFoods() async {
    setState(() => isLoading = true);
    final foods = await menuRepository.getPopularMenus();
    if (!mounted) return;
    setState(() {
      popularFoods = foods;
      isLoading = false;
    });
  }

  void _openAdminLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
    ).then((_) => _loadPopularFoods());
  }

  Widget buildPromoCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _promoController,
            itemCount: promos.length,
            onPageChanged: (page) => setState(() => _promoPage = page),
            itemBuilder: (context, index) {
              final promo = promos[index];
              final colors = promo['colors'] as List<Color>;

              return Container(
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  image: DecorationImage(
                    image: AssetImage(promo['image']),
                    fit: BoxFit.cover,
                    opacity: 0.4, // Agar teks tetap terbaca
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          promo['subtitle'],
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        promo['title'],
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, height: 1.1),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        promo['description'],
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(promos.length, (index) {
            final active = index == _promoPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 18 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: active ? kPrimary : Colors.grey.shade400,
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget buildNotificationButton() {
    return GestureDetector(
      onTap: widget.onNotificationTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const CircleAvatar(backgroundColor: Colors.white, child: Icon(Icons.notifications_none, color: kPrimary)),
          if (widget.unreadNotifications > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)),
                child: Text(widget.unreadNotifications > 9 ? '9+' : '${widget.unreadNotifications}', style: const TextStyle(color: Colors.white, fontSize: 10)),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildPopularSection() {
    if (isLoading) return const SizedBox(height: 250, child: Center(child: CircularProgressIndicator(color: kPrimary)));
    if (popularFoods.isEmpty) return const Center(child: Text('Belum ada menu.'));

    return SizedBox(
      height: 250,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: popularFoods.length,
        itemBuilder: (context, index) {
          final food = popularFoods[index];
          return SizedBox(
            width: 170,
            child: FoodCard(
              food: food,
              isFavorite: widget.isFavorite(food),
              onFavoriteTap: () {
                widget.onToggleFavorite(food);
                setState(() {});
              },
              onTap: () => openFoodDetail(context: context, food: food, onAddToCart: widget.onAddToCart, isFavorite: widget.isFavorite, onToggleFavorite: widget.onToggleFavorite),
              onLongPress: () => showFoodActions(context: context, food: food, onAddToCart: widget.onAddToCart, isFavorite: widget.isFavorite, onToggleFavorite: widget.onToggleFavorite),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = [
      {'name': 'Main Course', 'icon': Icons.restaurant},
      {'name': 'Snacks & Sides', 'icon': Icons.local_pizza},
      {'name': 'Bakery & Pastry', 'icon': Icons.bakery_dining},
      {'name': 'Desserts', 'icon': Icons.icecream},
      {'name': 'Coffee', 'icon': Icons.coffee},
      {'name': 'Non-Coffee Drinks', 'icon': Icons.local_cafe},
    ];
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('noom noom', style: TextStyle(color: kTextDark, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1.0)),
                    Text('Pesan makanan favoritmu sekarang', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Masuk sebagai Pihak Dapur',
                icon: const Icon(Icons.storefront, color: kPrimary),
                onPressed: () => _openAdminLogin(context),
              ),
              const SizedBox(width: 8),
              buildNotificationButton(),
            ],
          ),
          const SizedBox(height: 20),
          buildPromoCarousel(), // <-- Banner Statis Baru
          const SizedBox(height: 30),
          const Text('Explore Categories', style: TextStyle(color: kTextDark, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                return CategoryCard(
                  name: category['name'] as String,
                  icon: category['icon'] as IconData,
                  onTap: () => widget.onCategoryTap(category['name'] as String),
                );
              },
            ),
          ),
          const SizedBox(height: 30),
          const Text('Popular at noom noom', style: TextStyle(color: kTextDark, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          buildPopularSection(),
        ],
      ),
    );
  }
}