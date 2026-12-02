import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import '../models/review_model.dart';
import '../services/storage_service.dart';
import '../widgets/food_image.dart';

class DetailMenuScreen extends StatefulWidget {
  final Food food;
  final void Function(CartItemModel) onAddToCart;
  final bool Function(Food) isFavorite;
  final void Function(Food) onToggleFavorite;

  const DetailMenuScreen({
    super.key,
    required this.food,
    required this.onAddToCart,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  State<DetailMenuScreen> createState() => _DetailMenuScreenState();
}

class _DetailMenuScreenState extends State<DetailMenuScreen> {
  String selectedSize = '';
  final Set<String> selectedToppings = {};
  String selectedSpicy = '';
  int quantity = 1;
  List<Review> reviews = [];

  Map<String, int> get sizes => widget.food.sizes;
  Map<String, int> get toppings => widget.food.toppings;
  List<String> get spicyLevels => widget.food.spicyLevels;

  @override
  void initState() {
    super.initState();
    loadReviews();

    if (sizes.isNotEmpty) selectedSize = sizes.keys.first;
    if (spicyLevels.isNotEmpty) selectedSpicy = spicyLevels.first;
  }

  Future<void> loadReviews() async {
    final saved = await StorageService.loadReviews(widget.food.id);
    if (!mounted) return;
    setState(() => reviews = saved);
  }

  double get averageUserRating {
    if (reviews.isEmpty) return 0;
    final sum = reviews.fold<int>(0, (total, item) => total + item.rating);
    return sum / reviews.length;
  }

  String get toppingText {
    if (selectedToppings.isEmpty) return 'No Topping';
    return toppings.keys.where((name) => selectedToppings.contains(name)).join(', ');
  }

  int get unitPrice {
    int price = widget.food.price;
    // Jika user memilih ukuran, tambahkan harganya
    if (selectedSize.isNotEmpty && sizes.containsKey(selectedSize)) {
      price += sizes[selectedSize]!;
    }
    // Tambahkan harga topping yang dipilih
    for (final name in selectedToppings) {
      if (toppings.containsKey(name)) price += toppings[name]!;
    }
    return price;
  }

  int get totalPrice => unitPrice * quantity;

  void addToCart() {
    final cat = widget.food.category;
    final hasSize = cat == 'Main Course' || cat == 'Snacks & Sides' || cat == 'Coffee' || cat == 'Non-Coffee Drinks';
    final isFood = cat == 'Main Course' || cat == 'Snacks & Sides';

    final item = CartItemModel(
      food: widget.food,
      size: hasSize ? selectedSize : 'Small',
      topping: isFood ? toppingText : 'No Topping',
      spicy: isFood ? selectedSpicy : 'Not Spicy',
      unitPrice: unitPrice,
      quantity: quantity,
    );
    widget.onAddToCart(item);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${widget.food.name} ditambahkan ke keranjang'), backgroundColor: kSuccess, duration: const Duration(seconds: 2)),
    );
    Navigator.pop(context);
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: const TextStyle(color: kTextDark, fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  Widget buildSizeGroup() {
    if (sizes.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Ukuran'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: sizes.keys.map((key) {
            final extra = sizes[key]!;
            final isSelected = key == selectedSize;
            final label = extra > 0 ? '$key (+${formatRupiah(extra)})' : key;
            return ChoiceChip(
              label: Text(label),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: kPrimary,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(color: isSelected ? Colors.white : kTextDark, fontSize: 13),
              onSelected: (value) => setState(() => selectedSize = key),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget buildToppingGroup() {
    if (toppings.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Topping (boleh lebih dari satu)'),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: toppings.keys.map((name) {
              return CheckboxListTile(
                value: selectedToppings.contains(name),
                activeColor: kPrimary,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(name),
                secondary: Text('+${formatRupiah(toppings[name]!)}', style: const TextStyle(color: Colors.grey)),
                onChanged: (checked) {
                  setState(() {
                    if (checked == true) selectedToppings.add(name);
                    else selectedToppings.remove(name);
                  });
                },
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget buildSpicyGroup() {
    if (spicyLevels.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Level Pedas'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: spicyLevels.map((level) {
            final isSelected = level == selectedSpicy;
            return ChoiceChip(
              label: Text(level),
              selected: isSelected,
              showCheckmark: false,
              selectedColor: kPrimary,
              backgroundColor: Colors.white,
              labelStyle: TextStyle(color: isSelected ? Colors.white : kTextDark, fontSize: 13),
              onSelected: (value) => setState(() => selectedSpicy = level),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget buildInfo(Food food) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            if (food.rating > 0)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text(food.rating.toStringAsFixed(1), style: const TextStyle(color: kTextDark)),
                ],
              ),
            if (food.cuisine.isNotEmpty && food.cuisine != 'Beverage')
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.public, color: Colors.grey, size: 18),
                  const SizedBox(width: 4),
                  Text(food.cuisine, style: const TextStyle(color: kTextDark)),
                ],
              ),
          ],
        ),
        if (food.ingredients.isNotEmpty) ...[
          const SizedBox(height: 16),
          sectionTitle('Bahan-bahan'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: food.ingredients.map((name) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Text(name, style: const TextStyle(color: kTextDark, fontSize: 12)),
              );
            }).toList(),
          ),
          buildAllergenInfo(food),
        ],
      ],
    );
  }

  Widget buildAllergenInfo(Food food) {
    final allergens = food.allergens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        sectionTitle('Info Alergen'),
        if (allergens.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: kSuccess, size: 20),
                SizedBox(width: 8),
                Expanded(child: Text('Tidak ada alergen umum yang terdeteksi dari bahan.', style: TextStyle(color: kTextDark, fontSize: 13))),
              ],
            ),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: allergens.map((name) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.orange),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 16),
                    const SizedBox(width: 4),
                    Text(name, style: const TextStyle(color: kTextDark, fontSize: 12)),
                  ],
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 6),
        const Text('Perkiraan otomatis dari daftar bahan. Jika punya alergi berat, tanyakan dulu ke staf restoran.', style: TextStyle(color: Colors.grey, fontSize: 11)),
      ],
    );
  }

  Widget buildStars(int rating, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) => Icon(index < rating ? Icons.star : Icons.star_border, color: Colors.amber, size: size)),
    );
  }

  void confirmDeleteReview(Review review) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus ulasan?'),
        content: const Text('Ulasan ini akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await StorageService.deleteReview(review.id);
              await loadReviews();
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  Widget buildReviewCard(Review review) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(review.userName, style: const TextStyle(color: kTextDark, fontWeight: FontWeight.bold))),
              InkWell(
                onTap: () => confirmDeleteReview(review),
                child: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              buildStars(review.rating),
              const SizedBox(width: 8),
              Text(formatDateTime(review.createdAt), style: const TextStyle(color: Colors.grey, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 6),
          Text(review.comment, style: const TextStyle(color: kTextDark)),
        ],
      ),
    );
  }

  Widget buildReviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('Ulasan Pengguna'),
        Row(
          children: [
            if (reviews.isEmpty)
              const Expanded(child: Text('Belum ada ulasan untuk menu ini.', style: TextStyle(color: Colors.grey)))
            else ...[
              const Icon(Icons.star, color: Colors.amber, size: 22),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${averageUserRating.toStringAsFixed(1)} (${reviews.length} ulasan)',
                  style: const TextStyle(color: kTextDark, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        const Text('Ulasan hanya bisa ditulis oleh pembeli, lewat Riwayat Pesanan setelah pesanan selesai.', style: TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 12),
        ...reviews.map(buildReviewCard),
      ],
    );
  }

  Widget qtyButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: kPrimary, width: 1.5)),
        child: Icon(icon, color: kPrimary, size: 20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final favorite = widget.isFavorite(food);
    final cat = food.category;
    final hasSize = cat == 'Main Course' || cat == 'Snacks & Sides' || cat == 'Coffee' || cat == 'Non-Coffee Drinks';
    final hasTopping = cat == 'Main Course' || cat == 'Snacks & Sides';

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Detail Menu'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: favorite ? 'Hapus dari favorit' : 'Tambah ke favorit',
            icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
            onPressed: () {
              widget.onToggleFavorite(food);
              setState(() {});
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: FoodImage(food: food, height: 220, width: double.infinity),
                  ),
                  const SizedBox(height: 16),
                  Text(food.name, style: const TextStyle(color: kTextDark, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(formatRupiah(food.price), style: const TextStyle(color: kPrimary, fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(food.description, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                  const SizedBox(height: 12),
                  buildInfo(food),
                  const SizedBox(height: 20),

                  if (hasSize) buildSizeGroup(),
                  if (hasTopping) buildToppingGroup(),
                  if (hasTopping) buildSpicyGroup(),

                  buildReviewSection(),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  qtyButton(Icons.remove, () {
                    setState(() {
                      if (quantity > 1) quantity--;
                    });
                  }),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text('$quantity', style: const TextStyle(color: kTextDark, fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  qtyButton(Icons.add, () => setState(() => quantity++)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: addToCart,
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: Text('Add to Cart • ${formatRupiah(totalPrice)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}