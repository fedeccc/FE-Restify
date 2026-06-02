// ============================================================================
// FILE: checkout_time_helper.dart
// FUNGSI: Cek apakah waktu check-out sudah habis (lewat jam 14:00)
// ============================================================================

class CheckoutTimeHelper {
  // Jam check-out standar hotel: 14:00
  static const int jamCheckOutBatas = 14;

  // Cek apakah tanggal check-out sudah lewat dan jam sudah lewat 14:00
  // tanggalCheckOut format: 'YYYY-MM-DD'
  static bool apakahWaktuCheckoutHabis({
    required String tanggalCheckOut,
  }) {
    final DateTime sekarang = DateTime.now();

    // Pecah string tanggal jadi bagian-bagian
    final List<String> bagian = tanggalCheckOut.split('-');
    if (bagian.length != 3) return false;

    final int tahun = int.tryParse(bagian[0]) ?? 0;
    final int bulan = int.tryParse(bagian[1]) ?? 0;
    final int hari = int.tryParse(bagian[2]) ?? 0;

    final DateTime tglCheckout = DateTime(tahun, bulan, hari);
    final DateTime hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);

    // Kalau hari ini masih sebelum tanggal checkout, belum habis
    if (hariIni.isBefore(tglCheckout)) return false;

    // Kalau hari ini sudah lewat tanggal checkout, sudah habis
    if (hariIni.isAfter(tglCheckout)) return true;

    // Kalau hari ini sama dengan tanggal checkout, cek jamnya
    return sekarang.hour >= jamCheckOutBatas;
  }

  // Teks peringatan untuk banner merah di riwayat transaksi
  static const String pesanPeringatanCheckout =
      'PERINGATAN: Waktu Check-out Telah Habis! Harap Segera Menghubungi Resepsionis.';
}
