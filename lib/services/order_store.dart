import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart';

class OrderStore {
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  // Stream untuk mendengarkan perubahan pesanan secara real-time
  static Stream<List<OrderModel>> get ordersStream {
    return FirebaseFirestore.instance
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => OrderModel.fromJson(doc.data()))
        .toList());
  }

  static void notifyOrdersChanged() {
    revision.value++;
  }
}