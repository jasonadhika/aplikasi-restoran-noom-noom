import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  String get userId => _auth.currentUser?.uid ?? '';

  String? _sanitizeUsername(String input) {
    String clean = input.trim().toLowerCase();
    final validCharacters = RegExp(r'^[a-z0-9._]+$');
    if (!validCharacters.hasMatch(clean)) return null;
    return clean;
  }

  Future<String?> register(String username, String password) async {
    try {
      final cleanUsername = _sanitizeUsername(username);
      if (cleanUsername == null) return 'Username hanya boleh huruf, angka, titik, garis bawah.';
      if (password.length < 6) return 'Password minimal 6 karakter.';

      final email = '$cleanUsername@noomnoom.com';
      final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);

      if (credential.user != null) {
        // Cari voucher pembelian pertama dari database
        final vQuery = await _db.collection('vouchers').where('firstOrderOnly', isEqualTo: true).get();
        List<String> initialVouchers = [];
        if (vQuery.docs.isNotEmpty) {
          initialVouchers.add(vQuery.docs.first.id); // Simpan ID Voucher
        }

        await _db.collection('users').doc(credential.user!.uid).set({
          'username': cleanUsername,
          'createdAt': FieldValue.serverTimestamp(),
          'loyaltyPoints': 0,
          'address': '',
          'phone': '',
          'favorites': [],
          'notifications': [],
          'myVouchers': initialVouchers,
        });
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') return 'Password terlalu lemah.';
      if (e.code == 'email-already-in-use') return 'Username sudah dipakai.';
      return e.message;
    } catch (e) {
      return 'Terjadi kesalahan sistem.';
    }
  }

  Future<String?> login(String username, String password) async {
    try {
      final cleanUsername = _sanitizeUsername(username);
      if (cleanUsername == null) return 'Format username tidak valid.';
      final email = '$cleanUsername@noomnoom.com';
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Username atau password salah.';
      }
      return e.message;
    } catch (e) {
      return 'Terjadi kesalahan sistem.';
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      final doc = await _db.collection('users').doc(userId).get();
      if (doc.exists) return doc.data();
      return null;
    } catch (e) {
      return null;
    }
  }
  static const String _adminKey = 'is_admin_logged_in';

  Future<void> loginAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adminKey, true);
  }

  Future<bool> isAdminLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_adminKey) ?? false;
  }

  Future<void> logoutAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adminKey, false);
  }
}

final authService = AuthService();