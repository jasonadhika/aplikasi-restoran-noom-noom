import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/food_model.dart';
import '../models/voucher_model.dart';
import '../services/voucher_service.dart';

class AdminVoucherScreen extends StatefulWidget {
  const AdminVoucherScreen({super.key});
  @override
  State<AdminVoucherScreen> createState() => _AdminVoucherScreenState();
}

class _AdminVoucherScreenState extends State<AdminVoucherScreen> {
  void _showForm({VoucherModel? existing}) {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();

    final nameC = TextEditingController(text: existing?.name ?? '');
    final codeC = TextEditingController(text: existing?.code ?? '');
    final amountC = TextEditingController(text: existing?.amount.toString() ?? '0');
    final percentC = TextEditingController(text: existing?.percent.toString() ?? '0');
    final minC = TextEditingController(text: existing?.minSubtotal.toString() ?? '0');
    final maxC = TextEditingController(text: existing?.maxDiscount.toString() ?? '0');
    final termsC = TextEditingController(text: existing?.terms ?? '');

    bool currentIsActive = existing?.isActive ?? true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Voucher' : 'Tambah Voucher'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameC,
                    decoration: const InputDecoration(labelText: 'Nama Voucher'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
                  ),
                  TextFormField(
                    controller: codeC,
                    decoration: const InputDecoration(labelText: 'Kode Voucher (Huruf Besar)'),
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Kode wajib diisi' : null,
                  ),

                  // VALIDASI: Persen dan Nominal tidak boleh terisi bersamaan
                  Row(children: [
                    Expanded(child: TextFormField(
                      controller: percentC,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Diskon (%)'),
                      validator: (v) {
                        final val = int.tryParse(v ?? '0') ?? 0;
                        if (val > 100) return 'Maks 100%';
                        return null;
                      },
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(
                      controller: amountC,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'Atau Nominal (Rp)'),
                    )),
                  ]),

                  Row(children: [
                    Expanded(child: TextFormField(controller: minC, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Min. Belanja'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextFormField(controller: maxC, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly], decoration: const InputDecoration(labelText: 'Maks. Potongan', hintText: '0 = Tanpa batas'))),
                  ]),
                  TextFormField(controller: termsC, maxLines: 2, decoration: const InputDecoration(labelText: 'Syarat & Ketentuan')),

                  // Switch untuk mengaktifkan/menonaktifkan voucher
                  if (isEdit)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Status Aktif'),
                      value: currentIsActive,
                      activeThumbColor: kSuccess,
                      onChanged: (val) => setDialogState(() => currentIsActive = val),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;

                final percent = int.tryParse(percentC.text) ?? 0;
                final amount = int.tryParse(amountC.text) ?? 0;
                final code = codeC.text.trim().toUpperCase();

                // Validasi ganda: Cek kembar (kecuali dirinya sendiri saat edit)
                final isDuplicate = await voucherService.isCodeDuplicate(code, existing?.id);
                if (isDuplicate) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Kode voucher sudah dipakai!'), backgroundColor: Colors.red));
                  return;
                }

                // Validasi form
                if (percent > 0 && amount > 0) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Pilih salah satu: Persen ATAU Nominal.'), backgroundColor: Colors.red));
                  return;
                }
                if (percent == 0 && amount == 0) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Isi persen atau nominal potongan.'), backgroundColor: Colors.red));
                  return;
                }

                final v = VoucherModel(
                  id: existing?.id ?? '',
                  name: nameC.text.trim(),
                  code: code,
                  percent: percent,
                  amount: amount,
                  minSubtotal: int.tryParse(minC.text) ?? 0,
                  maxDiscount: int.tryParse(maxC.text) ?? 0,
                  terms: termsC.text.trim(),
                  isActive: currentIsActive, // <-- Simpan status Switch
                );

                if (isEdit) await voucherService.updateVoucher(v);
                else await voucherService.addVoucher(v);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(VoucherModel v) async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus Voucher?'),
          content: Text('Voucher ${v.name} akan dihapus.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus'),
            ),
          ],
        )
    );
    if (confirm == true) await voucherService.deleteVoucher(v.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(), backgroundColor: kPrimary,
        icon: const Icon(Icons.add, color: Colors.white), label: const Text('Tambah Voucher', style: TextStyle(color: Colors.white)),
      ),
      body: StreamBuilder<List<VoucherModel>>(
          stream: voucherService.getActiveVouchersStream(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final list = snapshot.data!;
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: list.length,
              itemBuilder: (context, index) {
                final v = list[index];
                return Card(
                  color: Colors.white, margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: ListTile(
                    title: Text('${v.name} (${v.code})', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Min. Belanja: Rp ${formatRupiah(v.minSubtotal)}'),
                        if (v.maxDiscount > 0) Text('Maks. Potongan: Rp ${formatRupiah(v.maxDiscount)}', style: const TextStyle(color: Colors.orange, fontSize: 12)),
                        Text(v.terms, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmDelete(v) // <-- Konfirmasi Hapus
                    ),
                    onTap: () => _showForm(existing: v),
                  ),
                );
              },
            );
          }
      ),
    );
  }
}