// ====== MODEL PROFIL PENGGUNA + PREFERENSI ======
class UserProfile {
  final String name;
  final String email;
  final String phone;
  final String address;
  final List<String> myVouchers;

  // Preferensi (diatur lewat Switch di halaman Profile)
  final int loyaltyPoints; // poin loyalitas
  final bool rememberChoices; // ingat pilihan checkout terakhir
  final String lastOrderType;
  final String lastPayment;
  final String lastBranch;

  const UserProfile({
    this.name = 'Kelompok 10',
    this.email = 'kelompok10@email.com',
    this.phone = '',
    this.address = '',
    this.loyaltyPoints = 0,
    this.rememberChoices = true,
    this.lastOrderType = 'delivery',
    this.lastPayment = 'Cash',
    this.lastBranch = '',
    this.myVouchers = const[],
  });

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
    int? loyaltyPoints,
    bool? rememberChoices,
    String? lastOrderType,
    String? lastPayment,
    String? lastBranch,
    List<String>? myVouchers,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      rememberChoices: rememberChoices ?? this.rememberChoices,
      lastOrderType: lastOrderType ?? this.lastOrderType,
      lastPayment: lastPayment ?? this.lastPayment,
      lastBranch: lastBranch ?? this.lastBranch,
      myVouchers: myVouchers ?? this.myVouchers,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'loyaltyPoints': loyaltyPoints,
      'rememberChoices': rememberChoices,
      'lastOrderType': lastOrderType,
      'lastPayment': lastPayment,
      'lastBranch': lastBranch,
      'myVouchers': myVouchers,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    const defaults = UserProfile();
    return UserProfile(
      name: json['name'] as String? ?? defaults.name,
      email: json['email'] as String? ?? defaults.email,
      phone: json['phone'] as String? ?? defaults.phone,
      address: json['address'] as String? ?? defaults.address,
      loyaltyPoints: json['loyaltyPoints'] as int? ?? defaults.loyaltyPoints,
      rememberChoices:
      json['rememberChoices'] as bool? ?? defaults.rememberChoices,
      lastOrderType: json['lastOrderType'] as String? ?? defaults.lastOrderType,
      lastPayment: json['lastPayment'] as String? ?? defaults.lastPayment,
      lastBranch: json['lastBranch'] as String? ?? defaults.lastBranch,
      myVouchers: List<String>.from(json['myVouchers'] ?? []),
    );
  }
}
const int rupiahPerPoint = 10000;
const int pointValue = 100;

int pointsFromSpend(int amount) {
  if (amount <= 0) return 0;
  return amount ~/ rupiahPerPoint;
}
