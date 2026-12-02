# 🍽️ Noom Noom - Aplikasi Pemesanan Makanan

Noom Noom adalah aplikasi pemesanan makanan berbasis Flutter yang mengusung tema *Warm Minimalist Restaurant*. Aplikasi ini tidak hanya dirancang untuk pelanggan (Customer), tetapi juga dilengkapi dengan **Dashboard Restoran (Admin)** untuk mengelola pesanan dan menu secara *real-time*.

Proyek ini dibuat untuk memenuhi tugas mata kuliah Mobile Programming.

---

## ✨ Fitur Utama

### 👤 Sisi Customer (Pelanggan)
- **Autentikasi:** Login dan Registrasi menggunakan Firebase Authentication (berbasis *Username*).
- **Multi-Device:** Data profil, riwayat, dan voucher tersimpan di *Cloud* (Firestore), sehingga bisa diakses dari perangkat mana pun.
- **Eksplorasi Menu:** Pencarian menu, filter berdasarkan 6 kategori utama (Main Course, Snacks, Bakery, Desserts, Coffee, Non-Coffee), dan pengurutan berdasarkan harga/rating.
- **Kustomisasi Menu:** Pilihan ukuran (Size), topping, dan level kepedasan yang **dinamis** sesuai pengaturan Admin.
- **Noom's Points:** Sistem poin loyalitas. Poin didapat setelah pesanan selesai dan bisa ditukar saat Checkout.
- **Sistem Voucher:** Customer dapat me-*redeem* kode voucher yang kemudian bisa dipakai untuk memotong harga belanja.
- **Alamat Pengiriman:** Integrasi API Nominatim (OpenStreetMap) untuk *autocomplete* alamat.
- **Notifikasi:** Mendapatkan notifikasi *real-time* ketika status pesanan berubah.
- **Ulasan:** Memberikan rating dan ulasan untuk menu yang sudah dipesan.
- **Favorit:** Menyimpan menu favorit.

### 👨‍🍳 Sisi Admin (Restoran/Dapur)
- **Login Khusus Admin:** Akses terpisah dari sisi Customer dengan keamanan sesi (tetap login jika aplikasi ditutup).
- **Filter Cabang:** Pesanan yang masuk difilter berdasarkan cabang restoran (Tanjung Duren, Untar, Mal Ciputra).
- **Manajemen Pesanan:**
    - Menerima notifikasi suara/getar saat ada pesanan baru.
    - Mengubah status pesanan dengan alur yang jelas (Menunggu -> Dikonfirmasi -> Disiapkan -> Selesai).
    - Membatalkan pesanan (otomatis mengembalikan stok dan voucher).
- **CRUD Menu:** Tambah, Edit, dan Hapus menu. Termasuk upload gambar menu langsung dari galeri HP.
- **Kelola Opsi Menu:** Mengatur bahan-bahan, asal masakan (cuisine), ukuran, topping, level pedas, dan stok.
- **CRUD Voucher:** Membuat dan mengelola voucher (diskon persen/nominal, minimal belanja, maksimal potongan).

---

## 🛠️ Teknologi yang Digunakan

- **Framework:** Flutter (Dart)
- **Database & Auth:** Firebase Cloud Firestore & Firebase Authentication
- **Penyimpanan Lokal:** SharedPreferences (untuk state keranjang & sesi admin)
- **Package Tambahan:**
    - `image_picker`: Mengambil gambar dari galeri.
    - `http`: Mengakses API Nominatim.
    - `audioplayers`: Memutar suara notifikasi pesanan baru.
    - `intl` / *custom formatter*: Format Rupiah.

---

## 🚀 Cara Menjalankan Project

### Prasyarat
1. Flutter SDK sudah terinstal.
2. Akun Firebase (untuk database).
3. Emulator Android/iOS atau HP fisik.

### Langkah-langkah
1. **Clone/Extract** project ini ke komputer Anda.
2. Buka terminal di folder project, lalu jalankan:
   ```bash
   flutter pub get