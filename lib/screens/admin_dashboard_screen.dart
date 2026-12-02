import 'package:flutter/material.dart';
import '../models/food_model.dart';
import '../services/auth_service.dart';
import 'admin_orders_screen.dart';
import 'admin_menu_screen.dart';
import 'admin_voucher_screen.dart';
import 'splash_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});
  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _currentIndex = 0;
  String _selectedBranch = branches.first;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Dashboard Restoran', style: TextStyle(fontSize: 18)),
            Text(_selectedBranch, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          ],
        ),
        backgroundColor: kTextDark,
        foregroundColor: Colors.white,
        actions: [
          // Tombol Logout dengan Konfirmasi
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Keluar',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Keluar dari Mode Admin?'),
                  content: const Text('Anda akan kembali ke halaman awal aplikasi.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Batal')
                    ),
                    ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await authService.logoutAdmin(); // Hapus status admin
                          if (context.mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (context) => const SplashScreen()),
                                  (route) => false,
                            );
                          }
                        },
                        child: const Text('Keluar')
                    ),
                  ],
                ),
              );
            },
          )
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildBranchSelection(),
          AdminOrdersScreen(branch: _selectedBranch, onBranchChanged: (newBranch) => setState(() => _selectedBranch = newBranch)),
          const AdminMenuScreen(),
          const AdminVoucherScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: kPrimary,
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.store), label: 'Cabang'),
          BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'Pesanan'),
          BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'Menu'),
          BottomNavigationBarItem(icon: Icon(Icons.local_offer), label: 'Voucher'),
        ],
      ),
    );
  }

  Widget _buildBranchSelection() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Pilih Cabang', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: kTextDark)),
        const SizedBox(height: 8),
        const Text('Pesanan masuk akan difilter berdasarkan cabang yang dipilih.', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 24),
        ...branches.map((branch) {
          final isSelected = branch == _selectedBranch;
          return Card(
            color: isSelected ? kPrimary : Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Icon(Icons.storefront, color: isSelected ? Colors.white : kPrimary, size: 32),
              title: Text(branch, style: TextStyle(color: isSelected ? Colors.white : kTextDark, fontWeight: FontWeight.bold)),
              trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.white) : null,
              onTap: () {
                setState(() => _selectedBranch = branch);
                setState(() => _currentIndex = 1);
              },
            ),
          );
        }).toList(),
      ],
    );
  }
}