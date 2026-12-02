import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../models/review_model.dart';
import '../services/storage_service.dart';

// Dialog menulis ulasan: pilih bintang + komentar.
// Ulasan disimpan bersama id pesanannya, dan hanya dibuka dari pesanan
// yang sudah selesai. Mengembalikan true jika ulasan berhasil disimpan.
Future<bool> showReviewDialog({
  required BuildContext context,
  required Food food,
  required String orderId,
}) async {
  int rating = 5;
  String? errorText;
  final commentController = TextEditingController();

  final submitted = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Ulasan ${food.name}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final star = index + 1;
                    return IconButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        setDialogState(() {
                          rating = star;
                        });
                      },
                      icon: Icon(
                        star <= rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 34,
                      ),
                    );
                  }),
                ),
                TextField(
                  controller: commentController,
                  maxLines: 3,
                  maxLength: 200,
                  decoration: InputDecoration(
                    hintText: 'Ceritakan pengalamanmu...',
                    errorText: errorText,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (commentController.text.trim().length < 3) {
                    setDialogState(() {
                      errorText = 'Ulasan minimal 3 karakter';
                    });
                    return;
                  }
                  Navigator.pop(ctx, true);
                },
                child: const Text('Kirim'),
              ),
            ],
          );
        },
      );
    },
  );

  if (submitted != true) return false;

  final profile = await StorageService.loadProfile();
  final now = DateTime.now();
  await StorageService.addReview(
    Review(
      id: now.microsecondsSinceEpoch.toString(),
      orderId: orderId,
      foodId: food.id,
      userName: profile.name,
      rating: rating,
      comment: commentController.text.trim(),
      createdAt: now,
    ),
  );
  return true;
}
