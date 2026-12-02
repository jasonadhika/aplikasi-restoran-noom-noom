import 'package:flutter/material.dart';
import 'dart:convert';
import '../models/food_model.dart';

class FoodImage extends StatelessWidget {
  final Food food;
  final double? width;
  final double? height;

  const FoodImage({
    super.key,
    required this.food,
    this.width,
    this.height,
  });

  Widget _placeholder() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[200],
      child: const Center(
        child: Icon(Icons.fastfood, size: 40, color: Colors.grey),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Coba render dari Base64 (Gambar unggahan Admin)
    if (food.imageBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(food.imageBase64);
        return Image.memory(
          bytes,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallbackToAsset(),
        );
      } catch (e) {
        // Jika Base64 corrupt, lanjut ke Asset
        return _fallbackToAsset();
      }
    }

    // 2. Jika tidak ada Base64, render dari Asset lokal
    return _fallbackToAsset();
  }

  Widget _fallbackToAsset() {
    // Jika path kosong, langsung tampilkan placeholder
    if (food.image.isEmpty || food.image == 'assets/images/placeholder.png') {
      return _tryAsset('assets/images/placeholder.png');
    }
    return _tryAsset(food.image);
  }

  // Fungsi untuk menebak ekstensi file jika Admin salah mengetik
  Widget _tryAsset(String path) {
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        // Jika file .png gagal, coba cari file dengan ekstensi lain (.jpg / .jpeg)
        if (path.endsWith('.png')) {
          return Image.asset(
            path.replaceAll('.png', '.jpg'),
            width: width, height: height, fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Image.asset(
              path.replaceAll('.png', '.jpeg'),
              width: width, height: height, fit: BoxFit.cover,
              // Jika semua ekstensi gagal, tampilkan ikon burger
              errorBuilder: (c, e, s) => _placeholder(),
            ),
          );
        }
        return _placeholder();
      },
    );
  }
}