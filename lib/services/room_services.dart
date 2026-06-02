import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fe_restify/config/api.config.dart';
import 'package:fe_restify/models/room_model.dart';
import 'package:fe_restify/services/auth_services.dart';

/// Layanan API kamar hotel.
class RoomServices {
  static MediaType _mediaTypeDariNamaFile(String namaFile) {
    final String lower = namaFile.toLowerCase();
    if (lower.endsWith('.png')) return MediaType('image', 'png');
    if (lower.endsWith('.webp')) return MediaType('image', 'webp');
    if (lower.endsWith('.gif')) return MediaType('image', 'gif');
    return MediaType('image', 'jpeg');
  }

  // Ambil semua tipe kamar dari backend (untuk dropdown di form tambah kamar)
  // GET /api/rooms/room-types
  static Future<List<Map<String, dynamic>>?> getRoomTypes() async {
    try {
      final String? token = await AuthServices.getToken();
      final http.Response response = await http.get(
        Uri.parse("${Apiconfig.baseUrl}/rooms/room-types"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => e as Map<String, dynamic>)
              .toList();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Ambil semua unit kamar fisik untuk panel admin CRUD
  // GET /api/rooms/units — satu baris = satu unit (101, 102, dst)
  static Future<List<RoomModel>?> getRoomUnits() async {
    try {
      final String? token = await AuthServices.getToken();
      final http.Response response = await http.get(
        Uri.parse("${Apiconfig.baseUrl}/rooms/units"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((item) => RoomModel.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<RoomModel>?> getRooms() async {
    try {
      final Uri url = Uri.parse("${Apiconfig.baseUrl}/rooms");
      final String? token = await AuthServices.getToken();
      final http.Response response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        if (responseData['success'] == true && responseData['data'] is List) {
          return (responseData['data'] as List)
              .map((item) => RoomModel.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Tambah unit kamar baru — kirim JSON dengan room_type_id + nomor_kamar
  // POST /api/rooms  (JSON biasa, bukan multipart)
  static Future<String?> createRoomUnit({
    required int roomTypeId,
    required String nomorKamar,
  }) async {
    try {
      final String? token = await AuthServices.getToken();
      if (token == null || token.isEmpty) return 'Sesi login habis, silakan login ulang.';

      final http.Response response = await http.post(
        Uri.parse("${Apiconfig.baseUrl}/rooms"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'room_type_id': roomTypeId,
          'nomor_kamar': nomorKamar,
          'status_kamar': 'tersedia',
        }),
      );

      Map<String, dynamic>? body;
      try { body = jsonDecode(response.body) as Map<String, dynamic>; } catch (_) {}

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (body != null && body['success'] == true) return null;
        return 'Server tidak mengembalikan status sukses.';
      }

      return body?['message']?.toString() ?? 'HTTP ${response.statusCode}';
    } catch (e) {
      return 'Koneksi gagal: $e';
    }
  }

  /// Tambah tipe kamar baru + auto-generate unit fisik (multipart karena ada foto).
  ///
  /// Alur data yang dikirim ke backend:
  /// - nama_tipe  : nama tipe kamar (misal "Deluxe Room")
  /// - deskripsi  : fasilitas dan keterangan kamar
  /// - harga      : harga per malam dalam Rupiah
  /// - stok_awal  : jumlah unit kamar fisik yang akan dibuat otomatis
  /// - nomor_awal : nomor kamar pertama (misal 101), backend akan buat 101, 102, 103, dst
  /// - kapasitas  : kapasitas tamu per kamar (default 2)
  /// - foto_tipe  : file foto kamar (opsional, dari galeri HP atau file explorer laptop)
  ///
  /// Return: null = sukses, String = pesan error
  static Future<String?> createRoomAdminWithPhoto({
    required String namaKamar,
    required String deskripsi,
    required int harga,
    required int stok,
    required int nomorAwal,   // nomor kamar pertama yang diinput admin
    XFile? fotoFile,
  }) async {
    try {
      // Ambil token JWT dari penyimpanan lokal HP untuk autentikasi
      final String? token = await AuthServices.getToken();
      if (token == null || token.isEmpty) {
        return 'Sesi login habis, silakan login ulang.';
      }

      // Buat request multipart karena ada kemungkinan file foto ikut dikirim
      final http.MultipartRequest request = http.MultipartRequest(
        'POST',
        Uri.parse("${Apiconfig.baseUrl}/rooms/room-types"),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      // Isi field teks yang dikirim ke backend
      request.fields['nama_tipe']  = namaKamar;   // nama tipe kamar
      request.fields['deskripsi']  = deskripsi;   // deskripsi fasilitas
      request.fields['harga']      = harga.toString();      // harga per malam
      request.fields['stok_awal']  = stok.toString();       // jumlah unit yang dibuat
      request.fields['nomor_awal'] = nomorAwal.toString();  // nomor kamar pertama
      request.fields['kapasitas']  = '2';                   // kapasitas default 2 tamu

      // Kalau admin memilih foto, baca bytes-nya dan lampirkan ke request
      if (fotoFile != null) {
        final List<int> bytes = await fotoFile.readAsBytes();
        String namaFile = fotoFile.name.trim();
        if (namaFile.isEmpty) namaFile = 'foto_tipe.jpg';
        if (!namaFile.contains('.')) namaFile = '$namaFile.jpg';
        request.files.add(
          http.MultipartFile.fromBytes(
            'foto_tipe',          // nama field yang diharapkan backend (multer)
            bytes,
            filename: namaFile,
            contentType: _mediaTypeDariNamaFile(namaFile),
          ),
        );
      }

      // Kirim request ke server dan tunggu respons
      final http.StreamedResponse streamed = await request.send();
      final http.Response response = await http.Response.fromStream(streamed);

      // Coba parse respons JSON dari server
      Map<String, dynamic>? body;
      try { body = jsonDecode(response.body) as Map<String, dynamic>; } catch (_) {}

      // Kalau status 201 (Created) atau 200 (OK) dan success=true, berarti berhasil
      if (response.statusCode == 201 || response.statusCode == 200) {
        if (body != null && body['success'] == true) return null; // null = sukses
        return 'Server tidak mengembalikan status sukses.';
      }

      // Kalau gagal, kembalikan pesan error dari server
      return body?['message']?.toString() ??
          body?['errors']?.toString() ??
          'HTTP ${response.statusCode}';
    } catch (e) {
      return 'Koneksi gagal: $e';
    }
  }

  static Future<bool> createRoomAdmin({
    required String namaKamar,
    required String deskripsi,
    required int harga,
    required int stok,
    int nomorAwal = 101,
  }) async {
    final String? err = await createRoomAdminWithPhoto(
      namaKamar: namaKamar,
      deskripsi: deskripsi,
      harga: harga,
      stok: stok,
      nomorAwal: nomorAwal,
    );
    return err == null;
  }

  static Future<Map<String, String>> _headersAdmin() async {
    final String? token = await AuthServices.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  static Future<bool> updateRoomAdmin({
    required int id,
    required int roomTypeId,
    required String nomorKamar,
  }) async {
    try {
      final http.Response response = await http.patch(
        Uri.parse("${Apiconfig.baseUrl}/rooms/$id"),
        headers: await _headersAdmin(),
        body: jsonEncode({
          'room_type_id': roomTypeId,
          'nomor_kamar': nomorKamar,
        }),
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteRoomAdmin(int id) async {
    try {
      final http.Response response = await http.delete(
        Uri.parse("${Apiconfig.baseUrl}/rooms/$id"),
        headers: await _headersAdmin(),
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
