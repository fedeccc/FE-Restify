import 'dart:io';

import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';

/// Simpan bytes PDF ke file lalu buka (Android / Windows / iOS).
Future<String?> savePdfBytes(List<int> bytes, int bookingId) async {
  try {
    final Directory dir = await getTemporaryDirectory();
    final String path =
        '${dir.path}${Platform.pathSeparator}invoice_booking_$bookingId.pdf';
    final File file = File(path);
    await file.writeAsBytes(bytes);
    await OpenFile.open(path);
    return null;
  } catch (e) {
    return 'Gagal menyimpan PDF: $e';
  }
}
