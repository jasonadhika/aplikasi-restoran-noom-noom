import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/food_model.dart';
import '../services/auth_service.dart';
import '../main.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  bool _isLogin = true; // Toggle antara Login dan Register
  bool _isLoading = false;
  String? _error;

  void _submit() async {
    setState(() { _isLoading = true; _error = null; });

    final user = _userController.text.trim();
    final pass = _passController.text;

    if (user.isEmpty || pass.isEmpty) {
      setState(() { _error = 'Semua kolom wajib diisi'; _isLoading = false; });
      return;
    }

    String? error;
    if (_isLogin) {
      error = await authService.login(user, pass);
    } else {
      error = await authService.register(user, pass);
    }

    if (!mounted) return;
    setState(() { _isLoading = false; _error = error; });

    if (error == null) {
      // JIKA BERHASIL: Ganti halaman sepenuhnya ke MainScreen
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
            (route) => false, // Hapus riwayat halaman login
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.restaurant_menu, size: 80, color: kPrimary),
                  const SizedBox(height: 16),
                  Text(
                    _isLogin ? 'Masuk ke Noom Noom' : 'Buat Akun Baru',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kTextDark),
                  ),
                  const SizedBox(height: 32),

                  // Input Username
                  TextField(
                    controller: _userController,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s'))
                    ],
                    decoration: InputDecoration(
                      labelText: 'Username',
                      prefixIcon: const Icon(Icons.person),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Input Password
                  TextField(
                    controller: _passController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Password (min. 6 karakter)',
                      prefixIcon: const Icon(Icons.lock),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(_isLogin ? 'Masuk' : 'Daftar', style: const TextStyle(fontSize: 16)),
                    ),
                  ),

                  TextButton(
                    onPressed: () {
                      setState(() { _isLogin = !_isLogin; _error = null; });
                    },
                    child: Text(_isLogin ? 'Belum punya akun? Daftar di sini' : 'Sudah punya akun? Masuk di sini'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}