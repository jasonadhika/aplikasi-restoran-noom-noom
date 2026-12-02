import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/voucher_model.dart';

class VoucherService {
  final CollectionReference _db = FirebaseFirestore.instance.collection('vouchers');

  Stream<List<VoucherModel>> getActiveVouchersStream() {
    return _db.where('isActive', isEqualTo: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => VoucherModel.fromJson(doc.id, doc.data() as Map<String, dynamic>)).toList());
  }

  // Fungsi validasi kode kembar
  Future<bool> isCodeDuplicate(String code, String? excludeId) async {
    final query = await _db.where('code', isEqualTo: code).get();
    if (query.docs.isEmpty) return false;

    // Jika hanya 1 dokumen dan itu adalah dokumen yang sedang diedit, bukan duplikat
    if (query.docs.length == 1 && query.docs.first.id == excludeId) return false;

    return true;
  }

  Future<VoucherModel?> validateVoucher(String code, int subtotal) async {
    final query = await _db.where('code', isEqualTo: code.toUpperCase()).where('isActive', isEqualTo: true).get();
    if (query.docs.isEmpty) return null;

    final voucher = VoucherModel.fromJson(query.docs.first.id, query.docs.first.data() as Map<String, dynamic>);
    if (subtotal < voucher.minSubtotal) return null;
    return voucher;
  }

  Future<void> addVoucher(VoucherModel voucher) async {
    await _db.add(voucher.toJson());
  }

  Future<void> updateVoucher(VoucherModel voucher) async {
    await _db.doc(voucher.id).update(voucher.toJson());
  }

  Future<void> deleteVoucher(String id) async {
    await _db.doc(id).delete();

    // Hapus ID voucher dari semua user yang memilikinya
    final users = await FirebaseFirestore.instance.collection('users').get();
    final batch = FirebaseFirestore.instance.batch();

    for (var user in users.docs) {
      final myVouchers = List<String>.from(user.data()['myVouchers'] ?? []);
      if (myVouchers.contains(id)) {
        myVouchers.remove(id);
        batch.update(user.reference, {'myVouchers': myVouchers});
      }
    }
    await batch.commit();
  }
}

final voucherService = VoucherService();