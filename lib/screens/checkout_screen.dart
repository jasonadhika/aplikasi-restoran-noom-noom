import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/food_model.dart';
import '../models/order_model.dart';
import '../models/profile_model.dart';
import '../models/voucher_model.dart';
import '../services/auth_service.dart';
import '../widgets/address_search_field.dart';
import 'order_detail_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final List<CartItemModel> cartItems;
  final int subtotal;
  final String orderType;
  final UserProfile profile;
  final void Function(OrderModel) onOrderPlaced;
  final void Function(OrderModel) onCancelOrder;
  final bool hasPreviousOrder;
  final String? initialVoucherCode;
  final Future<void> Function() onProfileRefresh; // <-- TAMBAHAN

  const CheckoutScreen({
    super.key,
    required this.cartItems,
    required this.subtotal,
    required this.profile,
    required this.onOrderPlaced,
    required this.onCancelOrder,
    required this.onProfileRefresh, // <-- TAMBAHAN
    this.hasPreviousOrder = false,
    this.initialVoucherCode,
    this.orderType = 'delivery',
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  late final TextEditingController addressController;
  final TextEditingController tableController = TextEditingController();
  final TextEditingController noteController = TextEditingController();

  late String selectedOrderType;
  late String selectedBranch;

  final List<String> paymentMethods = ['Cash', 'E-Wallet', 'Bank Transfer'];
  final Map<String, List<String>> paymentDetails = {
    'E-Wallet': ['GoPay', 'OVO', 'DANA', 'ShopeePay'],
    'Bank Transfer': ['BCA', 'Mandiri', 'BNI', 'BRI'],
  };
  late String selectedPayment;
  String selectedPaymentDetail = '';

  bool scheduleLater = false;
  DateTime? scheduledDate;
  TimeOfDay? scheduledTime;
  bool needCutlery = false;

  final TextEditingController voucherController = TextEditingController();
  VoucherModel? appliedVoucher;
  String? voucherError;
  bool usePoints = false;

  bool orderPlaced = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;

    selectedOrderType = widget.orderType;
    nameController = TextEditingController(text: profile.name);
    phoneController = TextEditingController(text: profile.phone);
    addressController = TextEditingController(text: profile.address);

    if (selectedOrderType == 'delivery') {
      selectedBranch = branches[0];
    } else {
      selectedBranch = branches[0];
      if (profile.rememberChoices && branches.contains(profile.lastBranch)) {
        selectedBranch = profile.lastBranch;
      }
    }

    selectedPayment = paymentMethods[0];
    if (profile.rememberChoices && paymentMethods.contains(profile.lastPayment)) {
      selectedPayment = profile.lastPayment;
    }
    selectedPaymentDetail = firstDetailOf(selectedPayment);

    if (widget.initialVoucherCode != null) {
      voucherController.text = widget.initialVoucherCode!;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    tableController.dispose();
    noteController.dispose();
    voucherController.dispose();
    super.dispose();
  }

  String firstDetailOf(String method) {
    final list = paymentDetails[method];
    if (list == null || list.isEmpty) return '';
    return list.first;
  }

  IconData paymentIcon(String method) {
    if (method == 'Cash') return Icons.payments;
    if (method == 'E-Wallet') return Icons.account_balance_wallet;
    return Icons.account_balance;
  }

  IconData orderTypeIcon(String type) {
    switch (type) {
      case 'dine-in': return Icons.restaurant;
      case 'takeaway': return Icons.shopping_bag;
      default: return Icons.delivery_dining;
    }
  }

  String orderTypeLabel(String type) {
    switch (type) {
      case 'dine-in': return 'Dine-In';
      case 'takeaway': return 'Takeaway';
      default: return 'Delivery';
    }
  }

  String orderTypeDescription(String type) {
    switch (type) {
      case 'dine-in': return 'Makan di tempat • Pilih cabang & nomor meja';
      case 'takeaway': return 'Bawa pulang • Pilih cabang • +Rp 2.000';
      default: return 'Diantar ke alamat • +Rp 10.000';
    }
  }

  int get currentFee {
    switch (selectedOrderType) {
      case 'dine-in': return 0;
      case 'takeaway': return takeawayCharge;
      default: return deliveryFee;
    }
  }

  String get feeLabel {
    switch (selectedOrderType) {
      case 'dine-in': return 'Service Charge';
      case 'takeaway': return 'Takeaway Charge';
      default: return 'Delivery Fee';
    }
  }

  int get voucherDiscount {
    if (appliedVoucher == null) return 0;
    return appliedVoucher!.discountFor(widget.subtotal);
  }

  int get availablePoints => widget.profile.loyaltyPoints;

  int get usablePoints {
    final maxByPrice = (widget.subtotal - voucherDiscount) ~/ pointValue;
    return availablePoints < maxByPrice ? availablePoints : maxByPrice;
  }

  int get pointsUsed => usePoints ? usablePoints : 0;
  int get pointsDiscount => pointsUsed * pointValue;

  int get pointsEarned => pointsFromSpend(widget.subtotal - voucherDiscount - pointsDiscount);

  int get currentTotal => widget.subtotal - voucherDiscount - pointsDiscount + currentFee;

  Future<void> redeemVoucher() async {
    final code = voucherController.text.trim().toUpperCase();
    if (code.isEmpty) return;

    setState(() => voucherError = null);

    // 1. Cari voucher berdasarkan kode
    final vQuery = await FirebaseFirestore.instance.collection('vouchers')
        .where('code', isEqualTo: code).where('isActive', isEqualTo: true).get();

    if (vQuery.docs.isEmpty) {
      setState(() => voucherError = 'Kode voucher tidak ditemukan atau tidak aktif.');
      return;
    }

    final voucherId = vQuery.docs.first.id;

    // 2. Cek apakah voucher sudah ada di akun (belum dipakai)
    if (widget.profile.myVouchers.contains(voucherId)) {
      setState(() => voucherError = 'Anda sudah memiliki voucher ini. Silakan cek daftar di bawah.');
      return;
    }

    // 3. CEK RIWAYAT: Apakah voucher ini sudah pernah dipakai di pesanan sebelumnya?
    final historyQuery = await FirebaseFirestore.instance
        .collection('all_orders')
        .where('userId', isEqualTo: authService.userId)
        .where('voucherId', isEqualTo: voucherId)
        .limit(1)
        .get();

    if (historyQuery.docs.isNotEmpty) {
      setState(() => voucherError = 'Voucher ini sudah pernah Anda gunakan sebelumnya.');
      return;
    }

    // 4. Jika lolos semua pengecekan, simpan ke profil
    final newVouchers = List<String>.from(widget.profile.myVouchers)..add(voucherId);
    await FirebaseFirestore.instance.collection('users').doc(authService.userId)
        .update({'myVouchers': newVouchers});

    setState(() {
      voucherError = null;
      voucherController.clear();
      if (!widget.profile.myVouchers.contains(voucherId)) {
        widget.profile.myVouchers.add(voucherId);
      }
    });

    await widget.onProfileRefresh();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Voucher berhasil ditambahkan! Silakan pilih di daftar bawah.')),
    );
  }

  void applyVoucher(VoucherModel voucher) {
    setState(() {
      appliedVoucher = voucher;
      voucherError = null;
      voucherController.text = voucher.code;
    });
  }

  void removeVoucher() {
    setState(() {
      appliedVoucher = null;
      voucherError = null;
      voucherController.clear();
    });
  }

  String get paymentText {
    if (selectedPaymentDetail.isEmpty) return selectedPayment;
    return '$selectedPayment - $selectedPaymentDetail';
  }

  DateTime? get scheduledDateTime {
    if (scheduledDate == null || scheduledTime == null) return null;
    return DateTime(scheduledDate!.year, scheduledDate!.month, scheduledDate!.day, scheduledTime!.hour, scheduledTime!.minute);
  }

  String formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: scheduledDate ?? now, firstDate: DateTime(now.year, now.month, now.day), lastDate: now.add(const Duration(days: 30)));
    if (picked != null && mounted) setState(() => scheduledDate = picked);
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: scheduledTime ?? TimeOfDay.now());
    if (picked != null && mounted) setState(() => scheduledTime = picked);
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Text(text, style: const TextStyle(color: kTextDark, fontSize: 17, fontWeight: FontWeight.bold)),
    );
  }

  Widget priceRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: bold ? kTextDark : Colors.grey, fontWeight: bold ? FontWeight.bold : FontWeight.normal, fontSize: bold ? 18 : 14)),
          Text(value, style: TextStyle(color: bold ? kPrimary : kTextDark, fontWeight: bold ? FontWeight.bold : FontWeight.w600, fontSize: bold ? 18 : 14)),
        ],
      ),
    );
  }

  InputDecoration inputDecoration({required String hint, required IconData icon}) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: kPrimary),
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    );
  }

  Widget buildOrderTypeOption(String type) {
    final isSelected = type == selectedOrderType;
    return GestureDetector(
      onTap: () => setState(() => selectedOrderType = type),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: isSelected ? kPrimary : Colors.grey.shade300, width: isSelected ? 2 : 1)),
        child: Row(
          children: [
            Icon(orderTypeIcon(type), color: kPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(orderTypeLabel(type), style: const TextStyle(color: kTextDark, fontWeight: FontWeight.w600)),
                  Text(orderTypeDescription(type), style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            Icon(isSelected ? Icons.check_circle : Icons.circle_outlined, color: isSelected ? kPrimary : Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget buildBranchSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedBranch,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: kPrimary),
          items: branches.map((branch) => DropdownMenuItem<String>(
            value: branch,
            child: Row(
              children: [
                const Icon(Icons.store, color: kPrimary, size: 20),
                const SizedBox(width: 10),
                Text(branch),
              ],
            ),
          )).toList(),
          onChanged: (value) => setState(() => selectedBranch = value!),
        ),
      ),
    );
  }

  Widget buildPaymentOption(String method) {
    final isSelected = method == selectedPayment;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: isSelected ? kPrimary : Colors.grey.shade300, width: isSelected ? 2 : 1)),
      child: RadioListTile<String>(
        value: method,
        groupValue: selectedPayment,
        activeColor: kPrimary,
        onChanged: (value) {
          if (value == null) return;
          setState(() { selectedPayment = value; selectedPaymentDetail = firstDetailOf(value); });
        },
        title: Row(
          children: [
            Icon(paymentIcon(method), color: kPrimary),
            const SizedBox(width: 12),
            Text(method, style: const TextStyle(color: kTextDark, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget buildPaymentDetailSelector() {
    final options = paymentDetails[selectedPayment] ?? [];
    if (options.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedPaymentDetail,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: kPrimary),
          items: options.map((name) => DropdownMenuItem<String>(value: name, child: Text(name))).toList(),
          onChanged: (value) => setState(() => selectedPaymentDetail = value!),
        ),
      ),
    );
  }

  Widget buildScheduleSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            activeThumbColor: kPrimary,
            title: const Text('Jadwalkan pesanan'),
            subtitle: Text(scheduleLater ? 'Pesanan diproses pada waktu yang dipilih' : 'Pesanan diproses sekarang', style: const TextStyle(fontSize: 12)),
            value: scheduleLater,
            onChanged: (value) => setState(() => scheduleLater = value),
          ),
          if (scheduleLater)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pickDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(scheduledDate == null ? 'Pilih Tanggal' : formatDate(scheduledDate!)),
                      style: OutlinedButton.styleFrom(foregroundColor: kPrimary, side: const BorderSide(color: kPrimary)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: pickTime,
                      icon: const Icon(Icons.access_time, size: 18),
                      label: Text(scheduledTime == null ? 'Pilih Jam' : scheduledTime!.format(context)),
                      style: OutlinedButton.styleFrom(foregroundColor: kPrimary, side: const BorderSide(color: kPrimary)),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget buildVoucherSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (appliedVoucher != null)
            Row(
              children: [
                const Icon(Icons.local_offer, color: kSuccess),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${appliedVoucher!.code} dipakai', style: const TextStyle(color: kTextDark, fontWeight: FontWeight.bold)),
                      Text('Hemat ${formatRupiah(voucherDiscount)}', style: const TextStyle(color: kSuccess, fontSize: 12)),
                    ],
                  ),
                ),
                TextButton(onPressed: removeVoucher, child: const Text('Hapus')),
              ],
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: voucherController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'Masukkan kode voucher',
                      prefixIcon: const Icon(Icons.local_offer_outlined, color: kPrimary),
                      errorText: voucherError,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: redeemVoucher, child: const Text('Redeem')),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Voucher Milik Anda (Pilih untuk dipakai)', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('vouchers')
                  .where(FieldPath.documentId, whereIn: widget.profile.myVouchers)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text('Belum ada voucher yang dimiliki.', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey)),
                  );
                }

                final vouchers = snapshot.data!.docs
                    .map((doc) => VoucherModel.fromJson(doc.id, doc.data() as Map<String, dynamic>))
                    .toList();

                return Column(
                  children: vouchers.map((voucher) {
                    final isEligible = widget.subtotal >= voucher.minSubtotal;
                    final errorMsg = isEligible ? null : 'Minimal belanja ${formatRupiah(voucher.minSubtotal)}';

                    return Card(
                      color: Colors.grey.shade50,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.grey.shade300)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        leading: const Icon(Icons.local_offer, color: kPrimary),
                        title: Text(voucher.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Potongan: ${voucher.percent > 0 ? "${voucher.percent}%" : "Rp ${voucher.amount}"}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            // Tampilkan info max discount jika ada
                            if (voucher.percent > 0 && voucher.maxDiscount > 0)
                              Text(
                                'Maks. potongan: ${formatRupiah(voucher.maxDiscount)}',
                                style: const TextStyle(fontSize: 11, color: Colors.blue),
                              ),
                            if (errorMsg != null)
                              Text(errorMsg, style: const TextStyle(color: Colors.red, fontSize: 11))
                            else
                              Text('Syarat: ${voucher.terms}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                          ],
                        ),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: isEligible ? kPrimary : Colors.grey, padding: const EdgeInsets.symmetric(horizontal: 12)),
                          onPressed: isEligible ? () => applyVoucher(voucher) : null,
                          child: const Text('Pakai', style: TextStyle(fontSize: 12, color: Colors.white)),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget buildPointsSection() {
    final canUse = usablePoints > 0;
    String subtitle;
    if (availablePoints == 0) subtitle = 'Kamu belum punya poin';
    else if (!canUse) subtitle = 'Punya $availablePoints poin (belum bisa dipakai)';
    else subtitle = 'Punya $availablePoints poin • pakai $usablePoints poin = potongan ${formatRupiah(usablePoints * pointValue)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            activeThumbColor: kPrimary,
            secondary: const Icon(Icons.stars, color: kPrimary),
            title: const Text('Tukar Noom\'s Points'),
            subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
            value: usePoints && canUse,
            onChanged: canUse ? (value) => setState(() => usePoints = value) : null,
          ),
          if (pointsEarned > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Kamu akan dapat +$pointsEarned poin setelah pesanan selesai.', style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ),
            ),
        ],
      ),
    );
  }

  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }

  void placeOrder() {
    if (orderPlaced) return;

    if (widget.cartItems.isEmpty) {
      showError('Keranjang belanja kosong.');
      return;
    }

    if (!formKey.currentState!.validate()) {
      showError('Periksa kembali data yang diisi');
      return;
    }

    DateTime? scheduledAt;
    if (scheduleLater) {
      scheduledAt = scheduledDateTime;
      if (scheduledAt == null) { showError('Pilih tanggal dan jam pesanan.'); return; }
      if (!scheduledAt.isAfter(DateTime.now())) { showError('Waktu pesanan harus lebih dari sekarang.'); return; }
    }

    final now = DateTime.now();
    final isDelivery = selectedOrderType == 'delivery';
    final isDineIn = selectedOrderType == 'dine-in';

    final order = OrderModel(
      id: OrderModel.makeId(now),
      createdAt: now,
      items: List<CartItemModel>.from(widget.cartItems),
      subtotal: widget.subtotal,
      fee: currentFee,
      feeLabel: feeLabel,
      total: currentTotal,
      voucherId: appliedVoucher?.id ?? '',
      voucherCode: appliedVoucher?.code ?? '',
      voucherDiscount: voucherDiscount,
      pointsUsed: pointsUsed,
      pointsDiscount: pointsDiscount,
      pointsEarned: pointsEarned,
      orderType: selectedOrderType,
      payment: paymentText,
      recipientName: nameController.text.trim(),
      phone: phoneController.text.trim(),
      address: isDelivery ? addressController.text.trim() : '',
      branch: selectedOrderType == 'delivery' ? branches[0] : selectedBranch,
      tableNumber: isDineIn ? tableController.text.trim() : '',
      scheduledAt: scheduledAt,
      needCutlery: isDineIn ? false : needCutlery,
      note: noteController.text.trim(),
    );

    order.lastNotifiedStatus = order.status;
    orderPlaced = true;
    widget.onOrderPlaced(order);
    showSuccessDialog(order);
  }

  void showSuccessDialog(OrderModel order) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              const Icon(Icons.check_circle, color: kSuccess, size: 80),
              const SizedBox(height: 12),
              const Text('Pesanan Berhasil!', style: TextStyle(color: kTextDark, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                'No. Pesanan: ${order.id}\n'
                    'Tipe: ${order.orderTypeLabel}\n'
                    'Total: ${formatRupiah(order.total)}\n'
                    'Pembayaran: ${order.payment}\n'
                    'Status: ${order.status}'
                    '${order.pointsEarned > 0 ? '\nPoin didapat: +${order.pointsEarned} (setelah selesai)' : ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(onPressed: () { Navigator.pop(ctx); Navigator.pop(context); }, child: const Text('Tutup')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => OrderDetailScreen(order: order, onCancelOrder: widget.onCancelOrder)),
                );
              },
              child: const Text('Lihat Pesanan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDelivery = selectedOrderType == 'delivery';
    final isDineIn = selectedOrderType == 'dine-in';

    return Scaffold(
      backgroundColor: kBackground,
      appBar: AppBar(title: const Text('Checkout'), backgroundColor: kPrimary, foregroundColor: Colors.white),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    sectionTitle('Tipe Pesanan'),
                    buildOrderTypeOption('dine-in'),
                    buildOrderTypeOption('takeaway'),
                    buildOrderTypeOption('delivery'),

                    if (!isDelivery) ...[
                      sectionTitle('Pilih Cabang'),
                      buildBranchSelector(),
                    ],

                    if (isDineIn) ...[
                      sectionTitle('Nomor Meja'),
                      TextFormField(
                        controller: tableController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: inputDecoration(hint: 'Contoh: 12', icon: Icons.table_restaurant),
                        validator: (value) => (value == null || value.trim().isEmpty) ? 'Nomor meja wajib diisi' : null,
                      ),
                    ],

                    sectionTitle('Data Penerima'),
                    TextFormField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: inputDecoration(hint: 'Nama penerima', icon: Icons.person),
                      validator: (value) => (value == null || value.trim().isEmpty) ? 'Nama penerima wajib diisi' : null,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: inputDecoration(hint: 'Nomor HP (contoh: 081234567890)', icon: Icons.phone),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) return 'Nomor HP wajib diisi';
                        if (text.length < 9 || text.length > 14) return 'Nomor HP harus 9 - 14 angka';
                        return null;
                      },
                    ),

                    if (isDelivery) ...[
                      sectionTitle('Alamat Pengiriman'),
                      AddressSearchField(
                        controller: addressController,
                        hintText: 'Ketik jalan, gedung, atau kawasan...',
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Alamat wajib diisi';
                          if (text.length < 10) return 'Alamat terlalu pendek (minimal 10 karakter)';
                          return null;
                        },
                      ),
                    ],

                    sectionTitle('Waktu Pemesanan'),
                    buildScheduleSection(),

                    sectionTitle('Tambahan'),
                    if (!isDineIn) ...[
                      Container(
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                        child: CheckboxListTile(
                          value: needCutlery,
                          activeColor: kPrimary,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text('Sertakan sendok & garpu'),
                          onChanged: (checked) => setState(() => needCutlery = checked ?? false),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextFormField(
                      controller: noteController,
                      maxLines: 2,
                      decoration: inputDecoration(hint: 'Catatan untuk restoran (opsional)', icon: Icons.edit_note),
                    ),

                    sectionTitle('Ringkasan Pesanan'),
                    Card(
                      color: Colors.white,
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: widget.cartItems.map((item) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${item.quantity}x ${item.food.name}', style: const TextStyle(color: kTextDark, fontWeight: FontWeight.w600)),
                                        Text(item.optionText, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Text(formatRupiah(item.total), style: const TextStyle(color: kTextDark, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),

                    sectionTitle('Voucher & Poin'),
                    buildVoucherSection(),
                    const SizedBox(height: 8),
                    buildPointsSection(),

                    sectionTitle('Metode Pembayaran'),
                    RadioGroup<String>(
                      groupValue: selectedPayment,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() { selectedPayment = value; selectedPaymentDetail = firstDetailOf(value); });
                      },
                      child: Column(
                        children: [
                          for (final method in paymentMethods) buildPaymentOption(method),
                        ],
                      ),
                    ),
                    buildPaymentDetailSelector(),
                  ],
                ),
              ),
            ),
          ),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  priceRow('Subtotal', formatRupiah(widget.subtotal)),
                  if (voucherDiscount > 0)
                    priceRow('Voucher ${appliedVoucher?.code ?? ""}', '-${formatRupiah(voucherDiscount)}'),
                  if (pointsDiscount > 0)
                    priceRow('Poin ($pointsUsed poin)', '-${formatRupiah(pointsDiscount)}'),
                  priceRow(feeLabel, formatRupiah(currentFee)),
                  const Divider(),
                  priceRow('Total Pembayaran', formatRupiah(currentTotal), bold: true),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: placeOrder,
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('Place Order', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}