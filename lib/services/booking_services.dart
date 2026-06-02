import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:fe_restify/config/api.config.dart';
import 'package:fe_restify/models/booking_model.dart';
import 'package:fe_restify/services/auth_services.dart';

/// [BookingServices] lapisan API untuk seluruh alur transaksi booking hotel.
class BookingServices {
  static Future<Map<String, String>> _headers() async {
    final String? token = await AuthServices.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  /// Buat booking.
  ///
  /// Return:
  /// - `{'id': int}` jika sukses
  /// - `{'error': String}` jika gagal (termasuk message HTTP 400 dari server)
  static Future<Map<String, dynamic>> createBooking({
    required int roomTypeId,
    required String checkIn,
    required String checkOut,
    required int jumlahKamar,
    required String metodeBayar,
    required String tipeTarif,
    int jumlahTamu = 2, // default 2 tamu, kirim 4 jika pilih 4 tamu
  }) async {
    try {
      final Uri url = Uri.parse("${Apiconfig.baseUrl}/bookings");
      final http.Response response = await http.post(
        url,
        headers: await _headers(),
        body: jsonEncode({
          'room_type_id': roomTypeId,
          'tanggal_check_in': checkIn,
          'tanggal_check_out': checkOut,
          'jumlah_kamar': jumlahKamar,
          'tipe_tarif': tipeTarif,
          'metode_bayar': metodeBayar,
          'jumlah_tamu': jumlahTamu, // dikirim ke backend untuk hitung surcharge
        }),
      );

      Map<String, dynamic>? body;
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {}

      if (response.statusCode == 201) {
        if (body?['success'] == true && body?['data'] != null) {
          final dynamic raw = body!['data'];
          if (raw is Map && raw['id'] != null) {
            final int? id = raw['id'] is int
                ? raw['id'] as int
                : int.tryParse(raw['id'].toString());
            if (id != null) return {'id': id};
          }
        }
        return {'error': 'Server tidak mengembalikan ID booking.'};
      }

      if (response.statusCode == 400) {
        final String msg = body?['message']?.toString() ??
            'Stok kamar tidak mencukupi / input tidak valid.';
        return {'error': msg};
      }

      final String msg =
          body?['message']?.toString() ?? 'Gagal booking (HTTP ${response.statusCode}).';
      return {'error': msg};
    } catch (e) {
      return {'error': 'Koneksi gagal: $e'};
    }
  }

  static Future<List<BookingModel>?> getBookings() async {
    try {
      final Uri url = Uri.parse("${Apiconfig.baseUrl}/bookings");
      final http.Response response = await http.get(
        url,
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => BookingModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> confirmPayment(int bookingId) async {
    try {
      final Uri url = Uri.parse(
        "${Apiconfig.baseUrl}/bookings/$bookingId/confirm-payment",
      );
      final http.Response response = await http.patch(
        url,
        headers: await _headers(),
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

  static Future<bool> cancelRefund(int bookingId) async {
    try {
      final Uri url = Uri.parse(
        "${Apiconfig.baseUrl}/bookings/$bookingId/cancel-refund",
      );
      final http.Response response = await http.patch(
        url,
        headers: await _headers(),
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

  static Future<bool> adminCheckIn(int bookingId) async {
    try {
      final Uri url = Uri.parse(
        "${Apiconfig.baseUrl}/bookings/$bookingId/check-in",
      );
      final http.Response response = await http.patch(
        url,
        headers: await _headers(),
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

  static Future<bool> adminCheckOut(int bookingId) async {
    try {
      final Uri url = Uri.parse(
        "${Apiconfig.baseUrl}/bookings/$bookingId/check-out",
      );
      final http.Response response = await http.patch(
        url,
        headers: await _headers(),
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

  static Future<bool> adminConfirmRefund(int bookingId) async {
    try {
      final Uri url = Uri.parse(
        "${Apiconfig.baseUrl}/bookings/$bookingId/confirm-refund",
      );
      final http.Response response = await http.patch(
        url,
        headers: await _headers(),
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

  // Ambil daftar unit kamar tersedia untuk booking tertentu (admin only)
  // GET /api/bookings/:id/available-rooms
  static Future<List<Map<String, dynamic>>?> getAvailableRooms(int bookingId) async {
    try {
      final Uri url = Uri.parse("${Apiconfig.baseUrl}/bookings/$bookingId/available-rooms");
      final http.Response response = await http.get(url, headers: await _headers());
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

  // Admin assign kamar fisik ke booking
  // PATCH /api/bookings/:id/assign-room
  static Future<bool> assignRoom(int bookingId, int roomId) async {
    try {
      final Uri url = Uri.parse("${Apiconfig.baseUrl}/bookings/$bookingId/assign-room");
      final http.Response response = await http.patch(
        url,
        headers: await _headers(),
        body: jsonEncode({'room_id': roomId}),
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
