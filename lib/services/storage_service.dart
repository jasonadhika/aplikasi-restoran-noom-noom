import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/food_model.dart';
import '../models/notification_model.dart';
import '../models/order_model.dart';
import '../models/profile_model.dart';
import '../models/review_model.dart';

class StorageService {
  static String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const String _cartKey = 'cart_items';

  static Future<void> saveCart(List<CartItemModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    final text = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString('${_cartKey}_$_uid', text);
  }

  static Future<List<CartItemModel>> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString('${_cartKey}_$_uid');
    if (text == null) return [];
    try {
      final list = jsonDecode(text) as List;
      return list.map((e) => CartItemModel.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) { return []; }
  }

  static Future<void> saveOrders(List<OrderModel> orders) async {
    for (var order in orders) {
      await _db.collection('all_orders').doc(order.id).set({
        ...order.toJson(),
        'userId': _uid,
      }, SetOptions(merge: true));
    }
  }

  static Future<void> saveProfile(UserProfile profile) async {
    await _db.collection('users').doc(_uid).set(profile.toJson(), SetOptions(merge: true));
  }

  static Future<UserProfile> loadProfile() async {
    try {
      final doc = await _db.collection('users').doc(_uid).get();
      if (doc.exists) return UserProfile.fromJson(doc.data()!);
      return const UserProfile();
    } catch (_) { return const UserProfile(); }
  }

  static Future<void> saveFavorites(List<Food> foods) async {
    final data = foods.map((f) => f.toJson()).toList();
    await _db.collection('users').doc(_uid).update({'favorites': data});
  }

  static Future<List<Food>> loadFavorites() async {
    try {
      final doc = await _db.collection('users').doc(_uid).get();
      if (doc.exists && doc.data()!.containsKey('favorites')) {
        final list = doc.data()!['favorites'] as List;
        return list.map((e) => Food.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (_) { return []; }
  }

  static Future<void> saveNotifications(List<AppNotification> list) async {
    final data = list.map((e) => e.toJson()).toList();
    await _db.collection('users').doc(_uid).update({'notifications': data});
  }

  static Future<List<AppNotification>> loadNotifications() async {
    try {
      final doc = await _db.collection('users').doc(_uid).get();
      if (doc.exists && doc.data()!.containsKey('notifications')) {
        final list = doc.data()!['notifications'] as List;
        return list.map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (_) { return []; }
  }

  static Future<List<Review>> _loadAllReviews() async {
    try {
      final snapshot = await _db.collection('reviews').get();
      return snapshot.docs.map((doc) => Review.fromJson(doc.data())).toList();
    } catch (_) { return []; }
  }

  static Future<List<Review>> loadReviews(int foodId) async {
    final all = await _loadAllReviews();
    final result = all.where((review) => review.foodId == foodId).toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  static Future<Set<int>> loadReviewedFoodIds(String orderId) async {
    final all = await _loadAllReviews();
    return all.where((review) => review.orderId == orderId).map((review) => review.foodId).toSet();
  }

  static Future<void> addReview(Review review) async {
    await _db.collection('reviews').doc(review.id).set(review.toJson());
  }

  static Future<void> deleteReview(String reviewId) async {
    await _db.collection('reviews').doc(reviewId).delete();
  }
}