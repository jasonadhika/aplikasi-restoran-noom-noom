import 'package:flutter/material.dart';

const Color kPrimary = Color(0xFFB86F52);
const Color kBackground = Color(0xFFF5EEE5);
const Color kTextDark = Color(0xFF3B302A);
const Color kSuccess = Color(0xFF7A8063);

const int deliveryFee = 10000;
const int takeawayCharge = 2000;

const List<String> branches = [
  'noom noom - Tanjung Duren',
  'noom noom - Untar',
  'noom noom - Mal Ciputra',
];

class Food {
  final int id;
  final String name;
  final String description;
  final int price;
  final String image;
  final String imageBase64;
  final String category;
  final double rating;

  // Field Dinamis
  final String cuisine;
  final List<String> ingredients;
  final Map<String, int> sizes;
  final Map<String, int> toppings;
  final List<String> spicyLevels;

  final int stock;
  final bool isAvailable;

  const Food({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.image,
    required this.category,
    this.imageBase64 = '',
    this.rating = 0,
    this.cuisine = '',
    this.ingredients = const [],
    this.sizes = const {},
    this.toppings = const {},
    this.spicyLevels = const [],
    this.stock = 99,
    this.isAvailable = true,
  });

  List<String> get allergens {
    final found = <String>[];
    final keywords = {
      'Susu': ['milk', 'cheese', 'butter', 'cream', 'susu', 'keju'],
      'Gluten': ['flour', 'bread', 'pasta', 'tepung', 'roti'],
      'Telur': ['egg', 'telur'],
      'Kacang': ['peanut', 'almond', 'kacang'],
      'Seafood': ['shrimp', 'fish', 'udang', 'ikan', 'crab'],
    };

    for (var entry in keywords.entries) {
      for (var ing in ingredients) {
        if (entry.value.any((k) => ing.toLowerCase().contains(k))) {
          found.add(entry.key);
          break;
        }
      }
    }
    return found;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id, 'name': name, 'description': description, 'price': price,
      'image': image, 'imageBase64': imageBase64, 'category': category,
      'rating': rating, 'cuisine': cuisine, 'ingredients': ingredients,
      'sizes': sizes, 'toppings': toppings, 'spicyLevels': spicyLevels,
      'stock': stock, 'isAvailable': isAvailable,
    };
  }

  factory Food.fromMap(Map<String, dynamic> map) {
    // PARSER SUPER AMAN UNTUK MAP
    Map<String, int> safeParseMap(dynamic val) {
      if (val == null) return {};
      if (val is Map) {
        Map<String, int> result = {};
        val.forEach((key, value) {
          if (value is num) {
            result[key.toString()] = value.toInt();
          } else if (value is String) {
            result[key.toString()] = int.tryParse(value) ?? 0;
          }
        });
        return result;
      }
      return {};
    }

    // PARSER AMAN UNTUK LIST
    List<String> safeParseList(dynamic val) {
      if (val == null) return [];
      if (val is List) return val.map((e) => e.toString()).toList();
      return [];
    }

    return Food(
      id: (map['id'] as num?)?.toInt() ?? 0,
      name: map['name'] as String? ?? 'Tanpa Nama',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toInt() ?? 0,
      image: map['image'] as String? ?? '',
      imageBase64: map['imageBase64'] as String? ?? '',
      category: map['category'] as String? ?? 'Main Course',
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      cuisine: map['cuisine'] as String? ?? '',
      ingredients: safeParseList(map['ingredients']),
      sizes: safeParseMap(map['sizes']),
      toppings: safeParseMap(map['toppings']),
      spicyLevels: safeParseList(map['spicyLevels']),
      stock: (map['stock'] as num?)?.toInt() ?? 99,
      isAvailable: map['isAvailable'] == null
          ? true
          : (map['isAvailable'] is bool)
          ? map['isAvailable'] as bool
          : (map['isAvailable'] as num).toInt() == 1,
    );
  }

  Map<String, dynamic> toJson() => toMap();
  factory Food.fromJson(Map<String, dynamic> json) => Food.fromMap(json);
}

class CartItemModel {
  final Food food;
  final String size;
  final String topping;
  final String spicy;
  final int unitPrice;
  int quantity;

  CartItemModel({
    required this.food, required this.size, required this.topping,
    required this.spicy, required this.unitPrice, this.quantity = 1,
  });

  factory CartItemModel.standard(Food food) {
    return CartItemModel(
      food: food,
      size: 'Standar', // Karena ini cepat, kita pakai standar
      topping: 'No Topping',
      spicy: 'Not Spicy',
      unitPrice: food.price, // Harga dasar
    );
  }

  int get total => unitPrice * quantity;

  String get optionText {
    List<String> opts = [];
    if (size.isNotEmpty && size != 'Standar') opts.add(size);
    if (topping.isNotEmpty && topping != 'No Topping') opts.add(topping);
    if (spicy.isNotEmpty && spicy != 'Not Spicy') opts.add(spicy);
    return opts.isEmpty ? 'Standar' : opts.join(' • ');
  }

  Map<String, dynamic> toJson() => {
    'food': food.toJson(), 'size': size, 'topping': topping,
    'spicy': spicy, 'unitPrice': unitPrice, 'quantity': quantity,
  };

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      food: Food.fromJson(json['food'] as Map<String, dynamic>),
      size: json['size'] as String? ?? '',
      topping: json['topping'] as String? ?? '',
      spicy: json['spicy'] as String? ?? '',
      unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    );
  }
}

String formatRupiah(int number) {
  final s = number.toString();
  final buffer = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buffer.write('.');
    buffer.write(s[i]);
  }
  return 'Rp $buffer';
}