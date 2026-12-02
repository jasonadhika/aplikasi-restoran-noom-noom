import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../widgets/food_actions.dart';
import '../widgets/food_card.dart';

class FavoritesScreen extends StatefulWidget {
  final List<Food> favorites;
  final void Function(CartItemModel) onAddToCart;
  final bool Function(Food) isFavorite;
  final void Function(Food) onToggleFavorite;

  const FavoritesScreen({
    super.key,
    required this.favorites,
    required this.onAddToCart,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  // Ubah favorit lalu segarkan daftar di layar ini
  void toggle(Food food) {
    widget.onToggleFavorite(food);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final foods = widget.favorites;

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Menu Favorit'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: foods.isEmpty
          ? const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border, size: 80, color: Colors.grey),
            SizedBox(height: 8),
            Text(
              'Belum ada menu favorit',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      )
          : GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: foods.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.66,
        ),
        itemBuilder: (context, index) {
          final food = foods[index];
          return FoodCard(
            food: food,
            isFavorite: widget.isFavorite(food),
            onFavoriteTap: () => toggle(food),
            onTap: () {
              openFoodDetail(
                context: context,
                food: food,
                onAddToCart: widget.onAddToCart,
                isFavorite: widget.isFavorite,
                onToggleFavorite: widget.onToggleFavorite,
              );
            },
            onLongPress: () {
              showFoodActions(
                context: context,
                food: food,
                onAddToCart: widget.onAddToCart,
                isFavorite: widget.isFavorite,
                onToggleFavorite: toggle,
              );
            },
          );
        },
      ),
    );
  }
}
