import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_model.dart';

class MenuRepository {
  final CollectionReference _menuCollection = FirebaseFirestore.instance.collection('menus');

  Food _docToFood(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    map['id'] = int.parse(doc.id);

    if (map['isAvailable'] is num) {
      map['isAvailable'] = (map['isAvailable'] as num).toInt() == 1;
    } else if (map['isAvailable'] is String) {
      map['isAvailable'] = (map['isAvailable'] as String).toLowerCase() == 'true';
    } else {
      // Jika null atau tipe lain, anggap true
      map['isAvailable'] = map['isAvailable'] ?? true;
    }

    return Food.fromMap(map);
  }

  // 1. Ambil semua menu lalu filter manual di aplikasi
  Future<List<Food>> getAllMenus() async {
    try {
      // Ambil SEMUA data tanpa where() agar tidak error
      final snapshot = await _menuCollection.get();
      final allFoods = snapshot.docs.map((doc) => _docToFood(doc)).toList();

      // Filter hanya yang isAvailable == true
      return allFoods.where((food) => food.isAvailable).toList();

    } catch (e) {
      print("Error getAllMenus: $e");
      return [];
    }
  }

  // 2. Untuk Admin (ambil semua tanpa filter)
  Future<List<Food>> getAllMenusForAdmin() async {
    try {
      final snapshot = await _menuCollection.get();
      return snapshot.docs.map((doc) => _docToFood(doc)).toList();
    } catch (e) {
      print("Error getAllMenusForAdmin: $e");
      return [];
    }
  }

  // 3. Pencarian lokal
  Future<List<Food>> searchMenus(String query) async {
    final all = await getAllMenus();
    return all.where((food) => food.name.toLowerCase().contains(query.toLowerCase())).toList();
  }

  // 4. Menu Populer (Ambil semua, urutkan di aplikasi)
  Future<List<Food>> getPopularMenus() async {
    try {
      final snapshot = await _menuCollection.get();
      final allFoods = snapshot.docs.map((doc) => _docToFood(doc)).toList();

      // Filter yang tersedia saja
      final available = allFoods.where((food) => food.isAvailable).toList();

      // Urutkan berdasarkan rating tertinggi
      available.sort((a, b) => b.rating.compareTo(a.rating));

      // Ambil 8 teratas
      return available.take(8).toList();

    } catch (e) {
      print("Error getPopularMenus: $e");
      return [];
    }
  }

  // CRUD Admin
  Future<void> insertMenu(Food food) async {
    await _menuCollection.doc(food.id.toString()).set(food.toMap());
  }

  Future<void> updateMenu(Food food) async {
    await _menuCollection.doc(food.id.toString()).update(food.toMap());
  }

  Future<void> deleteMenu(int id) async {
    await _menuCollection.doc(id.toString()).delete();
  }

  Future<Food?> getMenuById(int id) async {
    try {
      final doc = await _menuCollection.doc(id.toString()).get();
      if (doc.exists) return _docToFood(doc);
      return null;
    } catch (e) { return null; }
  }
}

final menuRepository = MenuRepository();