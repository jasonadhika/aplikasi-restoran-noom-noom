import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_model.dart';
import '../models/profile_model.dart';
import '../models/voucher_model.dart';
import '../services/auth_service.dart';

class VoucherScreen extends StatefulWidget {
  final UserProfile profile;
  final Future<void> Function() onProfileRefresh; // <-- Tambahkan callback refresh

  const VoucherScreen({super.key, required this.profile, required this.onProfileRefresh});

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  final TextEditingController _codeController = TextEditingController();
  String? _errorMsg;
  bool _isLoading = false;

  // Fungsi Redeem dari Halaman Voucher
  Future<void> _redeem() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      // 1. Cari voucher berdasarkan kode
      final vQuery = await FirebaseFirestore.instance.collection('vouchers')
          .where('code', isEqualTo: code).where('isActive', isEqualTo: true).get();

      if (vQuery.docs.isEmpty) {
        setState(() {
          _errorMsg = 'Kode voucher tidak ditemukan atau tidak aktif.';
          _isLoading = false;
        });
        return;
      }

      final voucherId = vQuery.docs.first.id;

      // 2. Cek apakah voucher sudah ada di akun
      if (widget.profile.myVouchers.contains(voucherId)) {
        setState(() {
          _errorMsg = 'Anda sudah memiliki voucher ini.';
          _isLoading = false;
        });
        return;
      }

      // 3. CEK RIWAYAT: Apakah voucher ini sudah pernah dipakai?
      final historyQuery = await FirebaseFirestore.instance
          .collection('all_orders')
          .where('userId', isEqualTo: authService.userId)
          .where('voucherId', isEqualTo: voucherId)
          .limit(1)
          .get();

      if (historyQuery.docs.isNotEmpty) {
        setState(() {
          _errorMsg = 'Voucher ini sudah pernah Anda gunakan sebelumnya.';
          _isLoading = false;
        });
        return;
      }

      // 4. Simpan ke Database
      final newVouchers = List<String>.from(widget.profile.myVouchers)..add(voucherId);
      await FirebaseFirestore.instance.collection('users').doc(authService.userId)
          .update({'myVouchers': newVouchers});

      // Refresh Profile di State Utama (MainScreen)
      await widget.onProfileRefresh();

      setState(() {
        _isLoading = false;
        _codeController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voucher berhasil ditambahkan!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      setState(() {
        _errorMsg = 'Terjadi kesalahan: $e';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Voucher Saya'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ===== FORM REDEEM DI ATAS =====
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Punya kode voucher baru?',
                    style: TextStyle(fontWeight: FontWeight.bold, color: kTextDark)
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _codeController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'Masukkan kode voucher',
                          prefixIcon: const Icon(Icons.local_offer_outlined, color: kPrimary),
                          errorText: _errorMsg,
                          isDense: true,
                          filled: true,
                          fillColor: kBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _redeem,
                        child: _isLoading
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                            : const Text('Redeem'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ===== DAFTAR VOUCHER MILIK USER =====
          Expanded(
            child: widget.profile.myVouchers.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_offer_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Belum ada voucher.', style: TextStyle(color: Colors.grey, fontSize: 16)),
                  Text('Masukkan kode di atas untuk menambahkan.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            )
                : FutureBuilder<List<VoucherModel>>(
              future: _loadVouchers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                final vouchers = snapshot.data ?? [];

                if (vouchers.isEmpty) {
                  return const Center(child: Text('Voucher tidak ditemukan.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: vouchers.length,
                  itemBuilder: (context, index) {
                    final v = vouchers[index];
                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(Icons.local_offer, color: kPrimary, size: 32),
                        title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kode: ${v.code}'),
                            Text('Min. Belanja: ${formatRupiah(v.minSubtotal)}'),
                            if (v.maxDiscount > 0) Text('Maks. Potongan: ${formatRupiah(v.maxDiscount)}', style: const TextStyle(color: Colors.orange, fontSize: 12)),
                            Text('Syarat: ${v.terms}', style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                        trailing: Text(
                          v.percent > 0 ? '${v.percent}%' : 'Rp ${v.amount}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: kSuccess, fontSize: 18),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Ambil data voucher dengan aman
  Future<List<VoucherModel>> _loadVouchers() async {
    if (widget.profile.myVouchers.isEmpty) return [];

    final List<VoucherModel> result = [];
    for (var i = 0; i < widget.profile.myVouchers.length; i += 30) {
      final chunk = widget.profile.myVouchers.sublist(i, i + 30 > widget.profile.myVouchers.length ? widget.profile.myVouchers.length : i + 30);
      final snapshot = await FirebaseFirestore.instance.collection('vouchers')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();

      result.addAll(snapshot.docs.map((doc) => VoucherModel.fromJson(doc.id, doc.data())));
    }
    return result;
  }
}