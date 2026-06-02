import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:fe_restify/config/api.config.dart';
import 'package:fe_restify/services/auth_services.dart';
import 'package:fe_restify/services/invoice_save_mobile.dart';
import 'package:fe_restify/utils/invoice_open.dart';

/// Unduh invoice PDF — endpoint: GET /api/bookings/:id/invoice (alias backend juga punya /pdf)
class InvoiceServices {
  static Future<String?> downloadInvoice(int bookingId) async {
    try {
      final String? token = await AuthServices.getToken();
      if (token == null || token.isEmpty) {
        return 'Login dulu untuk unduh PDF.';
      }

      // Coba endpoint /invoice dulu (versi baru), fallback ke /pdf jika 404.
      final Uri urlInvoice =
          Uri.parse("${Apiconfig.baseUrl}/bookings/$bookingId/invoice");
      http.Response response = await http.get(
        urlInvoice,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/pdf',
        },
      );

      if (response.statusCode == 404) {
        final Uri urlPdf =
            Uri.parse("${Apiconfig.baseUrl}/bookings/$bookingId/pdf");
        response = await http.get(
          urlPdf,
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/pdf',
          },
        );
      }

      if (response.statusCode != 200) {
        return 'Gagal unduh PDF (HTTP ${response.statusCode}).';
      }

      final List<int> bytes = response.bodyBytes;
      if (bytes.isEmpty) {
        return 'File PDF kosong dari server.';
      }

      if (kIsWeb) {
        final String? tokenWeb = await AuthServices.getToken();
        return openInvoiceOnWeb(
          '${Apiconfig.baseUrl}/bookings/$bookingId/invoice',
          tokenWeb ?? '',
        );
      }

      return savePdfBytes(bytes, bookingId);
    } catch (e) {
      return 'Error unduh PDF: $e';
    }
  }
}
