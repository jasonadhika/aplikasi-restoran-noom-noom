import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:io';
import '../models/food_model.dart';
import '../services/menu_repository.dart';
import '../widgets/food_image.dart';

class AdminMenuScreen extends StatefulWidget {
  const AdminMenuScreen({super.key});

  @override
  State<AdminMenuScreen> createState() => _AdminMenuScreenState();
}

class _AdminMenuScreenState extends State<AdminMenuScreen> {
  List<Food> menus = [];
  bool isLoading = true;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadMenus();
  }

  Future<void> _loadMenus() async {
    setState(() => isLoading = true);
    final data = await menuRepository.getAllMenusForAdmin();
    if (!mounted) return;
    setState(() {
      menus = data;
      isLoading = false;
    });
  }

  // Fungsi memilih gambar
  Future<String?> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 20,
        maxWidth: 500,
        maxHeight: 500,
      );
      if (image != null) {
        final bytes = await File(image.path).readAsBytes();
        return base64Encode(bytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gagal memilih gambar')));
      }
    }
    return null;
  }

  Future<void> _toggleAvailability(Food food) async {
    final updated = Food(
      id: food.id, name: food.name, description: food.description, price: food.price,
      image: food.image, imageBase64: food.imageBase64, category: food.category,
      cuisine: food.cuisine, ingredients: food.ingredients, sizes: food.sizes,
      toppings: food.toppings, spicyLevels: food.spicyLevels, rating: food.rating,
      stock: food.stock, isAvailable: !food.isAvailable,
    );
    await menuRepository.updateMenu(updated);
    _loadMenus();
  }

  Future<void> _deleteMenu(Food food) async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus Menu?'),
          content: Text('${food.name} akan dihapus permanen dari database.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Hapus')),
          ],
        )
    );
    if (confirm == true) {
      await menuRepository.deleteMenu(food.id);
      _loadMenus();
    }
  }

  void _showMenuForm({Food? existingFood}) {
    final isEdit = existingFood != null;
    final nameController = TextEditingController(text: existingFood?.name ?? '');
    final priceController = TextEditingController(text: existingFood?.price.toString() ?? '');
    final descController = TextEditingController(text: existingFood?.description ?? '');

    final ingController = TextEditingController(text: existingFood?.ingredients.join(', ') ?? '');
    final sizesController = TextEditingController(
        text: existingFood?.sizes.entries.map((e) => '${e.key}:${e.value}').join(', ') ?? 'Small:0, Medium:5000'
    );
    final toppingsController = TextEditingController(
        text: existingFood?.toppings.entries.map((e) => '${e.key}:${e.value}').join(', ') ?? ''
    );
    final spicyController = TextEditingController(text: existingFood?.spicyLevels.join(', ') ?? '');
    final stockController = TextEditingController(text: (existingFood?.stock ?? 99).toString());

    String selectedCategory = existingFood?.category ?? 'Main Course';
    String selectedCuisine = existingFood?.cuisine ?? 'Indonesian';

    // Simpan state gambar di dalam dialog
    String dialogImageBase64 = existingFood?.imageBase64 ?? '';

    final categories = ['Main Course', 'Snacks & Sides', 'Bakery & Pastry', 'Desserts', 'Coffee', 'Non-Coffee Drinks'];
    final cuisines = ['Indonesian', 'Japanese', 'Italian', 'Korean', 'Western', 'Beverage', 'Lainnya'];

    Map<String, int> parseOptions(String input) {
      Map<String, int> result = {};
      for (var item in input.split(',')) {
        final parts = item.split(':');
        if (parts.length == 2) {
          final key = parts[0].trim();
          final val = int.tryParse(parts[1].trim()) ?? 0;
          if (key.isNotEmpty) result[key] = val;
        }
      }
      return result;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isEdit ? 'Edit Menu' : 'Tambah Menu'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // BAGIAN GAMBAR
                    GestureDetector(
                      onTap: () async {
                        final base64Str = await _pickImage();
                        if (base64Str != null) {
                          setDialogState(() => dialogImageBase64 = base64Str);
                        }
                      },
                      child: Container(
                        height: 120, width: double.infinity,
                        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12)),
                        child: dialogImageBase64.isNotEmpty
                            ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(base64Decode(dialogImageBase64), fit: BoxFit.cover))
                            : const Icon(Icons.add_a_photo, size: 40, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nama Menu')),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: priceController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Harga Dasar'))),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(controller: stockController, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Stok'))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(controller: descController, maxLines: 2, decoration: const InputDecoration(labelText: 'Deskripsi')),
                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedCategory, decoration: const InputDecoration(labelText: 'Kategori'),
                            items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12)))).toList(),
                            onChanged: (val) => selectedCategory = val!,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedCuisine, decoration: const InputDecoration(labelText: 'Cuisine'),
                            items: cuisines.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12)))).toList(),
                            onChanged: (val) => selectedCuisine = val!,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const Text('Detail & Opsi Tambahan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),

                    TextField(controller: ingController, decoration: const InputDecoration(labelText: 'Bahan-bahan (Pisah Koma)', hintText: 'Nasi, Ayam, Keju')),
                    const SizedBox(height: 8),
                    TextField(controller: sizesController, decoration: const InputDecoration(labelText: 'Ukuran (Nama:Harga)', hintText: 'Small:0, Large:5000')),
                    const SizedBox(height: 8),
                    TextField(controller: toppingsController, decoration: const InputDecoration(labelText: 'Topping (Nama:Harga)', hintText: 'Cheese:5000')),
                    const SizedBox(height: 8),
                    TextField(controller: spicyController, decoration: const InputDecoration(labelText: 'Level Pedas (Pisah Koma)', hintText: 'Not Spicy, Hot')),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isEmpty || priceController.text.isEmpty) return;

                    final newFood = Food(
                      id: existingFood?.id ?? DateTime.now().millisecondsSinceEpoch,
                      name: nameController.text,
                      description: descController.text,
                      price: int.parse(priceController.text),
                      // Simpan gambar: Jika tidak ada upload baru, gunakan gambar lama. Jika tambah baru dan tidak upload, pakai placeholder.
                      image: (existingFood?.image == null || existingFood!.image.isEmpty)
                          ? 'assets/images/placeholder.png'
                          : existingFood.image,

                      imageBase64: dialogImageBase64,
                      category: selectedCategory,
                      cuisine: selectedCuisine,
                      ingredients: ingController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                      sizes: parseOptions(sizesController.text),
                      toppings: parseOptions(toppingsController.text),
                      spicyLevels: spicyController.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
                      stock: int.tryParse(stockController.text) ?? 99,
                      isAvailable: existingFood?.isAvailable ?? true,
                    );

                    if (isEdit) await menuRepository.updateMenu(newFood);
                    else await menuRepository.insertMenu(newFood);

                    if (ctx.mounted) Navigator.pop(ctx);
                    _loadMenus();
                  },
                  child: const Text('Simpan'),
                ),
              ],
            );
          }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showMenuForm(), backgroundColor: kPrimary,
        icon: const Icon(Icons.add, color: Colors.white), label: const Text('Tambah Menu', style: TextStyle(color: Colors.white)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: menus.length,
        itemBuilder: (context, index) {
          final food = menus[index];

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _showMenuForm(existingFood: food),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ===== 1. GAMBAR (KIRI) =====
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 90,
                        height: 110, // Tinggi gambar disamakan
                        child: FoodImage(food: food),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // ===== 2. INFORMASI (TENGAH) =====
                    Expanded(
                      child: SizedBox(
                        height: 110, // Kunci tinggi agar semua card sama
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Bagian Atas: Nama, Harga, Kategori
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  food.name,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kTextDark),
                                  maxLines: 1, overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(formatRupiah(food.price), style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold, fontSize: 14)),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                      child: Text(food.category, style: const TextStyle(fontSize: 9, color: Colors.blue, fontWeight: FontWeight.bold)),
                                    ),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                                      child: Text(food.cuisine, style: const TextStyle(fontSize: 9, color: Colors.orange, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            // Bagian Bawah: Stok, Ukuran, Topping (Sejajar)
                            Row(
                              children: [
                                _iconText(Icons.layers, '${food.stock}', food.stock > 0 ? Colors.grey : Colors.red),
                                const SizedBox(width: 10),
                                if (food.sizes.isNotEmpty) _iconText(Icons.straighten, '${food.sizes.length}', Colors.grey),
                                const SizedBox(width: 10),
                                if (food.toppings.isNotEmpty) _iconText(Icons.add_circle_outline, '${food.toppings.length}', Colors.grey),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ===== 3. AKSI (KANAN) =====
                    const SizedBox(width: 4),
                    SizedBox(
                      height: 110, // Kunci tinggi agar sejajar dengan gambar
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween, // Pisahkan tombol hapus ke atas, toggle ke bawah
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Tombol Hapus (Atas)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 22),
                            onPressed: () => _deleteMenu(food),
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                          ),

                          // Toggle Switch (Bawah)
                          Transform.scale(
                            scale: 0.7,
                            child: Switch(
                              value: food.isAvailable,
                              activeColor: kSuccess,
                              onChanged: (_) => _toggleAvailability(food),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _iconText(IconData icon, String text, Color color) {
    return Row(
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(text, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

