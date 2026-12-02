import 'package:flutter/material.dart';
import '../models/food_model.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  Widget _buildExpansion(String title, IconData icon, List<Widget> children) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: ExpansionTile(
        leading: Icon(icon, color: kPrimary),
        title: Text(
          title,
          style: const TextStyle(color: kTextDark, fontWeight: FontWeight.bold),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildText(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(color: Colors.black87, height: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Pusat Bantuan'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildExpansion('Cara Memesan', Icons.restaurant_menu, [
            _buildText('1. Buka tab Menu atau ketuk kategori di halaman Home.'),
            _buildText('2. Ketuk menu yang diinginkan untuk melihat detail, bahan, dan alergen.'),
            _buildText('3. Pilih ukuran, topping (bisa lebih dari satu), dan level kepedasan (jika tersedia).'),
            _buildText('4. Ketuk "Add to Cart". Anda bisa menambahkannya langsung lewat keranjang melayang di bawah.'),
            _buildText('5. Buka keranjang, lalu ketuk "Checkout". Isi data penerima dan alamat pengiriman dengan benar.'),
          ]),
          _buildExpansion('Pembayaran', Icons.payment, [
            _buildText('Kami menerima pembayaran melalui:'),
            _buildText('• Cash (Bayar di tempat / COD)'),
            _buildText('• E-Wallet (GoPay, OVO, DANA, ShopeePay)'),
            _buildText('• Bank Transfer (BCA, Mandiri, BNI, BRI)'),
            _buildText('Pesanan dianggap berhasil dibuat setelah Anda menekan tombol "Place Order" dan menerima nomor pesanan.'),
          ]),
          _buildExpansion('Pengiriman & Pengambilan', Icons.delivery_dining, [
            _buildText('• Delivery: Pesanan diantar ke alamat yang Anda isi. Dikenakan biaya ongkir Rp 10.000.'),
            _buildText('• Takeaway: Anda mengambil pesanan sendiri di cabang yang dipilih. Dikenakan biaya kemasan Rp 2.000.'),
            _buildText('• Dine-In: Makan di tempat. Pilih cabang dan isi nomor meja. Tanpa biaya tambahan.'),
            _buildText('Disarankan menggunakan fitur pencarian alamat saat mengisi alamat agar pengiriman lebih akurat.'),
          ]),
          _buildExpansion('Pesanan & Pembatalan', Icons.receipt_long, [
            _buildText('Anda dapat melihat status pesanan di halaman Riwayat Pesanan.'),
            _buildText('Status pesanan: Menunggu Konfirmasi > Dikonfirmasi > Sedang Disiapkan > Siap Diambil/Dalam Pengiriman > Selesai.'),
            _buildText('Pesanan HANYA dapat dibatalkan saat status masih "Menunggu Konfirmasi" atau "Dikonfirmasi". Jika dapur sudah menyiapkan makanan, pesanan tidak bisa dibatalkan secara sepihak.'),
          ]),
          _buildExpansion("Noom's Points", Icons.stars, [
            _buildText("Dapatkan 1 Noom's Point setiap belanja kelipatan Rp 10.000 (dihitung setelah potongan)."),
            _buildText("Poin akan otomatis masuk ke akun Anda setelah Admin (Pihak Dapur) menandai pesanan sebagai 'Selesai'."),
            _buildText("Selain itu, Anda mendapat bonus +1 Poin setiap kali mengulas semua menu dalam satu pesanan."),
            _buildText("Poin dapat ditukar saat Checkout (1 Poin = Rp 100)."),
          ]),
        ],
      ),
    );
  }
}