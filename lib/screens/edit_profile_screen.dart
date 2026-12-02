import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/food_model.dart';
import '../models/profile_model.dart';
import '../widgets/address_search_field.dart';

// Halaman edit profil. Hasilnya dikirim balik lewat Navigator.pop(context, profil)
class EditProfileScreen extends StatefulWidget {
  final UserProfile profile;

  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController emailController;
  late final TextEditingController phoneController;
  late final TextEditingController addressController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.profile.name);
    emailController = TextEditingController(text: widget.profile.email);
    phoneController = TextEditingController(text: widget.profile.phone);
    addressController = TextEditingController(text: widget.profile.address);
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    super.dispose();
  }

  InputDecoration inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: kPrimary),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  void save() {
    if (!formKey.currentState!.validate()) return;

    final updated = widget.profile.copyWith(
      name: nameController.text.trim(),
      email: emailController.text.trim(),
      phone: phoneController.text.trim(),
      address: addressController.text.trim(),
    );
    Navigator.pop(context, updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(
        title: const Text('Edit Profil'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            const Center(
              child: CircleAvatar(
                radius: 45,
                backgroundColor: kPrimary,
                child: Icon(Icons.person, size: 55, color: Colors.white),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: inputDecoration('Nama', Icons.person_outline),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: inputDecoration('Email', Icons.email_outlined),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Email wajib diisi';
                if (!text.contains('@') || !text.contains('.')) {
                  return 'Format email tidak valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: inputDecoration('Nomor HP', Icons.phone_outlined),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null; // boleh kosong
                if (text.length < 9 || text.length > 14) {
                  return 'Nomor HP harus 9 - 14 angka';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            AddressSearchField(
              controller: addressController,
              hintText: 'Alamat tersimpan',
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isNotEmpty && text.length < 10) {
                  return 'Alamat terlalu pendek (minimal 10 karakter)';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: save,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text(
                'Simpan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
