import 'dart:html' as html;
import 'package:http/http.dart' as http;

/// Web: buka tab baru untuk unduh PDF (window.open + token di query).
Future<String?> openInvoiceOnWeb(String apiUrl, String token) async {
  try {
    final String separator = apiUrl.contains('?') ? '&' : '?';
    final String urlDenganToken =
        token.isNotEmpty ? '$apiUrl${separator}access_token=$token' : apiUrl;

    // Sesuai instruksi: window.open langsung ke endpoint invoice
    html.window.open(urlDenganToken, '_blank');

    // Verifikasi singkat — kalau gagal, fallback fetch + blob
    final http.Response cek = await http.get(
      Uri.parse(apiUrl),
      headers: {
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
        'Accept': 'application/pdf',
      },
    );

    if (cek.statusCode == 200 && cek.bodyBytes.isNotEmpty) {
      return null;
    }

    if (cek.statusCode == 404 && !apiUrl.endsWith('/pdf')) {
      final String pdfUrl = apiUrl.replaceAll('/invoice', '/pdf');
      final http.Response cekPdf = await http.get(
        Uri.parse(pdfUrl),
        headers: {
          if (token.isNotEmpty) 'Authorization': 'Bearer $token',
          'Accept': 'application/pdf',
        },
      );
      if (cekPdf.statusCode == 200 && cekPdf.bodyBytes.isNotEmpty) {
        final html.Blob blob = html.Blob([cekPdf.bodyBytes], 'application/pdf');
        html.window.open(html.Url.createObjectUrlFromBlob(blob), '_blank');
        return null;
      }
      return 'Gagal unduh PDF (HTTP ${cekPdf.statusCode}).';
    }

    return 'Gagal unduh PDF (HTTP ${cek.statusCode}). Pastikan status paid/active.';
  } catch (e) {
    return 'Error unduh PDF di web: $e';
  }
}
