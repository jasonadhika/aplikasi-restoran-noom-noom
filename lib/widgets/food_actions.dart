import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../screens/detail_menu_screen.dart';

// Membuka halaman Detail Menu
void openFoodDetail({
  required BuildContext context,
  required Food food,
  required void Function(CartItemModel) onAddToCart,
  required bool Function(Food) isFavorite,
  required void Function(Food) onToggleFavorite,
}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => DetailMenuScreen(
        food: food,
        onAddToCart: onAddToCart,
        isFavorite: isFavorite,
        onToggleFavorite: onToggleFavorite,
      ),
    ),
  );
}

// Menampilkan menu opsi saat kartu makanan ditekan lama (long press)
void showFoodActions({
  required BuildContext context,
  required Food food,
  required void Function(CartItemModel) onAddToCart,
  required bool Function(Food) isFavorite,
  required void Function(Food) onToggleFavorite,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final favorite = isFavorite(food);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    food.name,
                    style: const TextStyle(
                      color: kTextDark,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline, color: kPrimary),
                title: const Text('Lihat Detail'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  openFoodDetail(
                    context: context,
                    food: food,
                    onAddToCart: onAddToCart,
                    isFavorite: isFavorite,
                    onToggleFavorite: onToggleFavorite,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.add_shopping_cart, color: kPrimary),
                title: const Text('Tambah Cepat ke Keranjang'),
                subtitle: const Text('Dengan pilihan standar'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onAddToCart(CartItemModel.standard(food));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${food.name} ditambahkan ke keranjang'),
                      backgroundColor: kSuccess,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              ListTile(
                leading: Icon(
                  favorite ? Icons.favorite : Icons.favorite_border,
                  color: kPrimary,
                ),
                title: Text(
                  favorite ? 'Hapus dari Favorit' : 'Tambah ke Favorit',
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onToggleFavorite(food);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
