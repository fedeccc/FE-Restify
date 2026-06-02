// Import foundation bawaan Flutter untuk mengakses variabel kIsWeb (untuk mendeteksi platform web secara dinamis)
import 'package:flutter/foundation.dart';

/// Kelas [Apiconfig] digunakan sebagai wadah terpusat konfigurasi REST API aplikasi Restify.
/// 
/// 💡 PENJELASAN UNTUK SIDANG:
/// Kelas ini memiliki kecerdasan pendeteksi platform secara otomatis (Auto-Platform Detection).
/// Jika dijalankan di Android/iOS, aplikasi memanggil IP Laptop Anda (192.168.1.15). Jika dijalankan di Web Browser,
/// aplikasi secara otomatis memanggil 'localhost' untuk menghindari pemblokiran kebijakan browser (CORS / Sandbox).
class Apiconfig {
  
  // Alamat URL API jika dijalankan di perangkat mobile (HP Fisik Android/iOS atau Emulator)
  static const String _mobileUrl = "http://192.168.1.16/api";

  // Alamat URL API jika dijalankan pada Platform Web Browser (menggunakan localhost untuk bypass CORS)
  static const String _webUrl = "http://localhost:3000/api";

  /// Properti GET statis baseurl yang dibaca di seluruh file service Anda.
  /// Properti ini secara otomatis menyeleksi URL mana yang aktif berdasarkan jenis platform:
  /// - Jika [kIsWeb] bernilai `true`, ia mengembalikan webUrl ("http://localhost:3000/api").
  /// - Jika [kIsWeb] bernilai `false` (Mobile), ia mengembalikan [_mobileUrl] ("http://192.168.1.15:3000/api").
  static String get baseUrl {
    return kIsWeb ? _webUrl : _mobileUrl;
  }

  /// URL dasar server tanpa `/api` — untuk gambar di folder `/uploads/`.
  static String get serverRoot {
    return kIsWeb ? 'http://localhost:3000' : 'http://192.168.1.16:3000';
  }

  /// Membentuk URL lengkap foto kamar dari nama file di database.
  static String fotoKamarUrl(String? namaFile) {
    if (namaFile == null || namaFile.trim().isEmpty) return '';
    return '$serverRoot/uploads/${namaFile.trim()}';
  }
}
