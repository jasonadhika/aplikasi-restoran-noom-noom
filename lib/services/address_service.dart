import 'dart:convert';
import 'package:http/http.dart' as http;

class AddressResult {
  final String displayName;
  final double lat;
  final double lon;

  AddressResult({required this.displayName, required this.lat, required this.lon});
}

class AddressService {
  static const String _baseUrl = 'https://nominatim.openstreetmap.org/search';

  // Sesuai kebijakan Nominatim, kita harus menyertakan User-Agent yang jelas.
  // Ganti email di bawah dengan email Anda yang sebenarnya.
  static const Map<String, String> _headers = {
    'User-Agent': 'NoomNoomApp/1.0 (kelompok10@email.com)',
    'Accept': 'application/json',
  };

  Future<List<AddressResult>> searchAddress(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      // Batasi hasil (limit=5) dan formatnya json
      final url = Uri.parse('$_baseUrl?q=${Uri.encodeComponent(query)}&format=json&limit=5&addressdetails=1');

      final response = await http.get(url, headers: _headers).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        return data.map((item) => AddressResult(
          displayName: item['display_name'] as String,
          lat: double.parse(item['lat'].toString()),
          lon: double.parse(item['lon'].toString()),
        )).toList();
      }
      return [];
    } catch (e) {
      // Jika error/timeout, kembalikan list kosong. User tetap bisa ketik manual.
      return [];
    }
  }
}

final addressService = AddressService();