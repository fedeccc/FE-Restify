import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fe_restify/config/api.config.dart';
import 'package:fe_restify/models/booking_model.dart';
import 'package:fe_restify/services/auth_services.dart';
import 'package:fe_restify/services/booking_services.dart';
import 'package:fe_restify/services/invoice_services.dart';
import 'package:fe_restify/utils/checkout_time_helper.dart';
import 'package:fe_restify/utils/invoice_open.dart';

class HistoryBookingView extends StatefulWidget {
  const HistoryBookingView({super.key});

  @override
  State<HistoryBookingView> createState() => _HistoryBookingViewState();
}

class _HistoryBookingViewState extends State<HistoryBookingView> {

  // Daftar booking yang ditampilkan di layar
  List<BookingModel> _daftarBooking = [];

  // true = sedang ambil data dari server, false = sudah selesai
  bool _sedangMemuat = true;

  // true = sedang proses aksi (konfirmasi/batal), agar tombol tidak bisa diklik dua kali
  bool _loadingAksi = false;

  @override
  void initState() {
    super.initState();
    // Ambil data dari server saat halaman pertama kali dibuka
    _ambilDataBooking();
  }

  // Fungsi utama: ambil data riwayat booking dari backend via HTTP GET
  // Dipanggil di initState dan setiap kali user kembali ke halaman ini
  Future<void> _ambilDataBooking() async {
    // Tampilkan loading spinner
    setState(() => _sedangMemuat = true);

    // Panggil service yang akan kirim GET /api/bookings ke backend
    final List<BookingModel>? hasil = await BookingServices.getBookings();

    // Pastikan widget masih ada sebelum update UI
    if (!mounted) return;

    // Simpan hasil ke variabel _daftarBooking, lalu update tampilan
    setState(() {
      _daftarBooking = hasil ?? []; // kalau null, pakai list kosong
      _sedangMemuat = false;
    });
  }

  String _formatRupiah(int harga) {
    final String s = harga.toString();
    final StringBuffer b = StringBuffer();
    int c = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      b.write(s[i]);
      c++;
      if (c % 3 == 0 && i != 0) b.write('.');
    }
    return 'Rp ${b.toString().split('').reversed.join('')}';
  }

  Future<void> _konfirmasiBayar(BookingModel b) async {
    setState(() => _loadingAksi = true);
    final bool ok = await BookingServices.confirmPayment(b.id);
    setState(() => _loadingAksi = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Pembayaran dikonfirmasi (Paid).' : 'Gagal konfirmasi bayar'),
      backgroundColor: ok ? Colors.green : Colors.red,
    ));
    // Kalau berhasil, ambil ulang data agar tampilan ter-update
    if (ok) _ambilDataBooking();
  }

  Future<void> _unduhPdf(BookingModel b) async {
    String? error;
    if (kIsWeb) {
      final String? token = await AuthServices.getToken();
      error = await openInvoiceOnWeb(
        '${Apiconfig.baseUrl}/bookings/${b.id}/invoice',
        token ?? '',
      );
    } else {
      error = await InvoiceServices.downloadInvoice(b.id);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(error == null ? 'PDF invoice dibuka' : error),
      backgroundColor: error == null ? Colors.green : Colors.red,
      duration: const Duration(seconds: 4),
    ));
  }

  Future<void> _batalkanRefund(BookingModel b) async {
    setState(() => _loadingAksi = true);
    final bool ok = await BookingServices.cancelRefund(b.id);
    setState(() => _loadingAksi = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Pesanan dibatalkan, menunggu refund admin' : 'Gagal batalkan'),
      backgroundColor: ok ? Colors.orange : Colors.red,
    ));
    if (ok) _ambilDataBooking();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF1E3A5F),
        automaticallyImplyLeading: false,
        iconTheme: const IconThemeData(color: Colors.white),
        // Tombol refresh manual — user bisa tap jika mau muat ulang
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Muat ulang',
            onPressed: _sedangMemuat ? null : _ambilDataBooking,
          ),
        ],
      ),
      backgroundColor: Colors.grey[50],

      // Body: tampilkan loading, kosong, atau daftar booking
      body: _sedangMemuat

          // Sedang loading → tampilkan spinner di tengah layar
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1E3A5F)))

          // Sudah selesai tapi list kosong → tampilkan pesan
          : _daftarBooking.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 56, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      const Text(
                        'Belum ada transaksi',
                        style: TextStyle(color: Colors.grey, fontSize: 15),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _ambilDataBooking,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                )

              // Ada data → tampilkan list booking dengan pull-to-refresh
              : RefreshIndicator(
                  // Pull-to-refresh: user tarik ke bawah untuk muat ulang
                  onRefresh: _ambilDataBooking,
                  color: const Color(0xFF1E3A5F),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _daftarBooking.length,
                    itemBuilder: (context, index) {
                      final b = _daftarBooking[index];
                      return _buildKartuBooking(b);
                    },
                  ),
                ),
    );
  }

  // Widget kartu untuk satu item booking
  Widget _buildKartuBooking(BookingModel b) {
    final bool checkoutHabis = CheckoutTimeHelper.apakahWaktuCheckoutHabis(
      tanggalCheckOut: b.tanggalCheckOut,
    );
    final bool tampilkanBanner = checkoutHabis &&
        (b.status == 'active' || b.status == 'paid');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Nama tipe kamar
            Text(
              b.namaKamar.isNotEmpty ? b.namaKamar : 'Kamar #${b.roomTypeId}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),

            // Nomor kamar fisik
            if (b.sudahDialokasikan)
              Text(
                'Kamar No: ${b.tampilNomorKamar}',
                style: const TextStyle(color: Color(0xFF1E3A5F), fontWeight: FontWeight.w600),
              )
            else if (b.status == 'paid')
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 2, bottom: 2),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green),
                ),
                child: const Text(
                  'Pembayaran Berhasil! Nomor kamar akan dialokasikan oleh admin saat check-in.',
                  style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 12),
                ),
              )
            else
              const Text(
                'Kamar: Menunggu alokasi admin',
                style: TextStyle(color: Colors.orange, fontStyle: FontStyle.italic),
              ),

            Text('Check-in: ${b.tanggalCheckIn}'),
            Text('Check-out: ${b.tanggalCheckOut}'),
            Text('Tarif: ${b.tipeTarif} | Bayar: ${b.metodeBayar.toUpperCase()}'),
            Text('Total: ${_formatRupiah(b.totalHarga)}'),
            Text(
              'Status: ${b.statusLabel}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),

            // Tombol unduh invoice PDF
            if (b.status == 'paid' || b.status == 'active' || b.status == 'completed') ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _loadingAksi ? null : () => _unduhPdf(b),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                  label: const Text('Unduh Invoice PDF'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB71C1C),
                    side: const BorderSide(color: Color(0xFFB71C1C)),
                  ),
                ),
              ),
            ],

            // Banner peringatan checkout
            if (tampilkanBanner) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red[700],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  CheckoutTimeHelper.pesanPeringatanCheckout,
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],

            // Tombol konfirmasi bayar QR
            if (b.isQr && b.status == 'pending') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loadingAksi ? null : () => _konfirmasiBayar(b),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700]),
                  child: const Text('Konfirmasi Pembayaran QR'),
                ),
              ),
            ],

            // Tombol batalkan + refund (hanya untuk tarif flexible)
            if (b.isFlexible && b.belumCheckIn &&
                b.status != 'butuh_refund' && b.status != 'cancelled') ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loadingAksi ? null : () => _batalkanRefund(b),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  child: const Text('Batalkan Pesanan (Refund 100%)'),
                ),
              ),
            ],

          ],
        ),
      ),
    );
  }
}
