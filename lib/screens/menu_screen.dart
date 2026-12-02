import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../services/menu_repository.dart';
import '../widgets/food_actions.dart';
import '../widgets/food_card.dart';

class MenuScreen extends StatefulWidget {
  final String initialCategory;
  final void Function(CartItemModel) onAddToCart;
  final bool Function(Food) isFavorite;
  final void Function(Food) onToggleFavorite;

  const MenuScreen({
    super.key,
    required this.initialCategory,
    required this.onAddToCart,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  static const String allGroups = 'Semua Masakan';
  static const String sortDefault = 'Urutan Default';
  static const String sortPriceLow = 'Harga Termurah';
  static const String sortPriceHigh = 'Harga Termahal';
  static const String sortRatingHigh = 'Rating Tertinggi';
  static const List<String> sortOptions = [sortDefault, sortPriceLow, sortPriceHigh, sortRatingHigh];

  late String selectedCategory;
  String selectedGroup = allGroups;
  String selectedSort = sortDefault;
  String searchText = '';

  final TextEditingController searchController = TextEditingController();

  List<Food> menus = [];
  bool isLoading = false;
  String? error;

  // 6 Kategori Utama Baru
  final List<String> categoryList = [
    'All',
    'Main Course',
    'Snacks & Sides',
    'Bakery & Pastry',
    'Desserts',
    'Coffee',
    'Non-Coffee Drinks',
  ];

  @override
  void initState() {
    super.initState();
    selectedCategory = widget.initialCategory;
    if (!categoryList.contains(selectedCategory)) selectedCategory = 'All';
    loadMenus();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadMenus() async {
    setState(() {
      isLoading = true;
      error = null;
    });
    try {
      final query = searchText.trim();
      final result = query.isEmpty
          ? await menuRepository.getAllMenus()
          : await menuRepository.searchMenus(query);
      if (!mounted) return;
      setState(() {
        menus = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = 'Gagal memuat data dari database lokal';
        isLoading = false;
      });
    }
  }

  void onSearchChanged(String value) {
    setState(() => searchText = value);
    loadMenus();
  }

  List<Food> sortFoods(List<Food> foods) {
    final result = List<Food>.from(foods);
    if (selectedSort == sortPriceLow) {
      result.sort((a, b) => a.price.compareTo(b.price));
    } else if (selectedSort == sortPriceHigh) {
      result.sort((a, b) => b.price.compareTo(a.price));
    } else if (selectedSort == sortRatingHigh) {
      result.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return result;
  }

  void open(Food food) {
    openFoodDetail(context: context, food: food, onAddToCart: widget.onAddToCart, isFavorite: widget.isFavorite, onToggleFavorite: widget.onToggleFavorite);
  }

  Widget buildGrid(List<Food> foods) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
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
          onFavoriteTap: () => widget.onToggleFavorite(food),
          onTap: () => open(food),
          onLongPress: () => showFoodActions(context: context, food: food, onAddToCart: widget.onAddToCart, isFavorite: widget.isFavorite, onToggleFavorite: widget.onToggleFavorite),
        );
      },
    );
  }

  Widget messageBox({required IconData icon, required String text}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Icon(icon, size: 48, color: Colors.grey),
          const SizedBox(height: 8),
          Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget buildGroupDropdown() {
    final groups = menus.map((food) => food.cuisine).where((c) => c.isNotEmpty && c != 'Beverage').toSet().toList();
    groups.sort();
    final items = [allGroups, ...groups];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: items.contains(selectedGroup) ? selectedGroup : allGroups,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: kPrimary),
          items: items.map((group) => DropdownMenuItem<String>(
            value: group,
            child: Row(
              children: [
                const Icon(Icons.public, color: kPrimary, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(group, overflow: TextOverflow.ellipsis)),
              ],
            ),
          )).toList(),
          onChanged: (value) => setState(() => selectedGroup = value ?? allGroups),
        ),
      ),
    );
  }

  Widget buildSortDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedSort,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: kPrimary),
          items: sortOptions.map((option) => DropdownMenuItem<String>(
            value: option,
            child: Row(
              children: [
                const Icon(Icons.sort, color: kPrimary, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(option, overflow: TextOverflow.ellipsis)),
              ],
            ),
          )).toList(),
          onChanged: (value) => setState(() => selectedSort = value ?? sortDefault),
        ),
      ),
    );
  }

  Widget buildMenuSection() {
    final filtered = menus.where((food) {
      final matchCategory = selectedCategory == 'All' || food.category == selectedCategory;
      final matchGroup = selectedGroup == allGroups || food.cuisine == selectedGroup;
      return matchCategory && matchGroup;
    }).toList();
    final foods = sortFoods(filtered);

    Widget content;
    if (isLoading) {
      content = const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: CircularProgressIndicator(color: kPrimary)));
    } else if (error != null) {
      content = messageBox(icon: Icons.error_outline, text: error!);
    } else if (foods.isEmpty) {
      content = messageBox(icon: Icons.search_off, text: 'Menu tidak ditemukan');
    } else {
      content = buildGrid(foods);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (menus.isNotEmpty) ...[
          buildGroupDropdown(),
          const SizedBox(height: 8),
        ],
        buildSortDropdown(),
        const SizedBox(height: 12),
        content,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Menu Restoran', style: TextStyle(color: kTextDark, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Cari makanan...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchText.isEmpty ? null : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  searchController.clear();
                  onSearchChanged('');
                },
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: categoryList.length,
              itemBuilder: (context, index) {
                final category = categoryList[index];
                final isSelected = category == selectedCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: isSelected,
                    showCheckmark: false,
                    selectedColor: kPrimary,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : kTextDark),
                    onSelected: (value) => setState(() => selectedCategory = category),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          buildMenuSection(),
        ],
      ),
    );
  }
}