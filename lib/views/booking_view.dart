// Import package material bawaan Flutter untuk mengakses komponen UI berbasis Material Design
import 'package:flutter/material.dart';

// Import kelas RoomModel agar data kamar hotel memiliki tipe data objek yang jelas dan aman (Type-Safe)
import 'package:fe_restify/models/room_model.dart';

// Import kelas BookingServices untuk memanggil REST API transaksi pemesanan kamar hotel
import 'package:fe_restify/services/booking_services.dart';

// Halaman riwayat transaksi setelah bayar QR / COD
import 'package:fe_restify/views/history_booking_view.dart';

// Import widget CustomButton kustom yang reusable untuk bagian tombol aksi utama
import 'package:fe_restify/widgets/button/custom_button.dart';

// Import widget CustomTextField kustom yang reusable untuk kolom input teks tanggal check-in & check-out
import 'package:fe_restify/widgets/form/custom_text_field.dart';

/// Kelas [BookingView] adalah widget Stateful (StatefulWidget) yang menampilkan halaman transaksi pemesanan hotel.
class BookingView extends StatefulWidget {
  /// Properti [room] menampung data model kamar pilihan user yang dikirim dari halaman katalog
  final RoomModel room;

  /// Constructor [BookingView] dengan parameter wajib [room] pendukung Null Safety
  const BookingView({super.key, required this.room});

  @override
  State<BookingView> createState() => _BookingViewState();
}

class _BookingViewState extends State<BookingView> {
  // Controller untuk membaca dan mengontrol teks input tanggal Check-In
  final TextEditingController _checkInController = TextEditingController();

  // Controller untuk membaca dan mengontrol teks input tanggal Check-Out
  final TextEditingController _checkOutController = TextEditingController();

  // Penanda boolean state untuk melacak status loading saat transaksi sedang diproses di server
  bool _isLoading = false;

  // ID booking terakhir (untuk unduh invoice PDF)
  int? _bookingIdBaru;

  // Pilihan tarif lokal: 'basic' (normal) atau 'flexible' (+10%, refundable) — dikelola setState
  String _tipeTarif = 'basic';

  // Pilihan pembayaran: 'qr' (konfirmasi di riwayat) atau 'cod' (bayar di tempat)
  String _metodeBayar = 'qr';

  // Jumlah tamu yang akan menginap — dipilih dari dropdown (2 atau 4)
  int _jumlahTamu = 2;

  // Counter jumlah kamar dipesan (min 1, max = sisa stok)
  int jumlahKamarDipesan = 1;

  /// Fungsi [formatRupiah] mengubah nominal harga mentah (integer) menjadi format mata uang Rupiah yang formal.
  String formatRupiah(int harga) {
    final String hargaStr = harga.toString();
    final StringBuffer buffer = StringBuffer();
    int count = 0;
    
    for (int i = hargaStr.length - 1; i >= 0; i--) {
      buffer.write(hargaStr[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    
    final String reversed = buffer.toString().split('').reversed.join('');
    return "Rp $reversed";
  }

  /// Dialog simulasi QR dummy — setelah bayar panggil confirmPayment lalu ke riwayat.
  void _showQrPaymentDialog(int bookingId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Bayar via QR (Simulasi)',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.network(
                'https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=Restify-Hotel-Demo-QR',
                height: 220,
                width: 220,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.qr_code_2_rounded,
                  size: 180,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Scan QR ini untuk menyelesaikan pembayaran , dan klik tombol di bawah ini jika sudah bayar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () async {
                  Navigator.of(dialogCtx).pop();
                  setState(() => _isLoading = true);
                  final bool ok = await BookingServices.confirmPayment(bookingId);
                  setState(() => _isLoading = false);
                  if (!mounted) return;
                  if (ok) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const HistoryBookingView(),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Gagal konfirmasi pembayaran QR.'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green[700],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Saya Sudah Bayar',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _keRiwayatCod() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pesanan COD tercatat. Menunggu validasi admin.'),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HistoryBookingView()),
    );
  }

  /// Fungsi [_handleCreateBooking] mengesahkan masukan form dan mengirim request transaksi pemesanan ke server.
  Future<void> _handleCreateBooking() async {
    if (widget.room.stok <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Stok kamar sedang habis."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final String checkIn = _checkInController.text.trim();
    final String checkOut = _checkOutController.text.trim();

    if (checkIn.isEmpty || checkOut.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Semua kolom tanggal wajib diisi!"),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final Map<String, dynamic> hasil = await BookingServices.createBooking(
      roomTypeId: widget.room.tipeKamar.id,
      checkIn: checkIn,
      checkOut: checkOut,
      tipeTarif: _tipeTarif,
      metodeBayar: _metodeBayar,
      jumlahKamar: jumlahKamarDipesan,
      jumlahTamu: _jumlahTamu, // kirim pilihan tamu ke backend
    );

    setState(() {
      _isLoading = false;
    });

    if (!mounted) return;

    final int? bookingId = hasil['id'] is int ? hasil['id'] as int : null;
    final String? error = hasil['error']?.toString();

    if (bookingId != null) {
      _bookingIdBaru = bookingId;
      if (_metodeBayar == 'qr') {
        _showQrPaymentDialog(bookingId);
      } else {
        _keRiwayatCod();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? "Pemesanan gagal. Silakan coba lagi."),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  @override
  void dispose() {
    _checkInController.dispose();
    _checkOutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Pemesanan Kamar",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.indigo,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 2,
      ),
      backgroundColor: Colors.grey[50],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Kamar Yang Anda Pilih",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.indigo[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.king_bed_rounded,
                        color: Colors.indigo,
                        size: 36,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Kamar ${widget.room.nomorKamar}",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          
                          // FIX 1: Panggil nama tipe dari dalam objek tipeKamar
                          Text(
                            widget.room.tipeKamar.namaTipe,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          
                          // FIX 2: Panggil harga dari dalam objek tipeKamar
                          Text(
                            formatRupiah(widget.room.tipeKamar.harga),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.indigo,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sisa Stok: ${widget.room.stok} Kamar',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: widget.room.stok > 0 ? Colors.green[700] : Colors.red,
              ),
            ),
            const SizedBox(height: 20),

            // ==================================================================
            // PILIHAN TARIF: BASIC vs FLEXIBLE (+10%)
            // ==================================================================
            const Text(
              'Pilih Opsi Tarif',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: const Text('Basic Rate'),
                    subtitle: const Text('Harga normal, non-refundable'),
                    value: 'basic',
                    groupValue: _tipeTarif,
                    onChanged: (v) => setState(() => _tipeTarif = v!),
                  ),
                  RadioListTile<String>(
                    title: const Text('Flexible Rate'),
                    // FIX 3: Ambil harga lewat widget.room.tipeKamar.harga
                    subtitle: Text(
                      'Harga +10% (${formatRupiah((widget.room.tipeKamar.harga * 1.1).round())}/malam), refundable',
                    ),
                    value: 'flexible',
                    groupValue: _tipeTarif,
                    onChanged: (v) => setState(() => _tipeTarif = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ==================================================================
            // METODE BAYAR
            // ==================================================================
            const Text(
              'Metode Pembayaran',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: const Text('Bayar via QR'),
                    subtitle: const Text('Konfirmasi di Riwayat Transaksi'),
                    value: 'qr',
                    groupValue: _metodeBayar,
                    onChanged: (v) => setState(() => _metodeBayar = v!),
                  ),
                  RadioListTile<String>(
                    title: const Text('Bayar di Tempat (COD)'),
                    subtitle: const Text('Batal otomatis jika tidak check-in di hari H'),
                    value: 'cod',
                    groupValue: _metodeBayar,
                    onChanged: (v) => setState(() => _metodeBayar = v!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ==================================================================
            // FORM INPUT TANGGAL
            // ==================================================================
            const Text(
              "Tentukan Tanggal Menginap",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    CustomTextField(
                      controller: _checkInController,
                      labelText: "Tanggal Check-In (YYYY-MM-DD)",
                      prefixIcon: Icons.calendar_month_outlined,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      controller: _checkOutController,
                      labelText: "Tanggal Check-Out (YYYY-MM-DD)",
                      prefixIcon: Icons.calendar_today_outlined,
                    ),
                    const SizedBox(height: 8),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "* Contoh format input: 2026-05-25",
                        style: TextStyle(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // ==================================================================
            // JUMLAH KAMAR (COUNTER)
            // ==================================================================
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.indigo.withOpacity(0.15)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Jumlah Kamar",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        Text(
                          "Maksimal sesuai sisa stok",
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        color: Colors.indigo,
                        onPressed: jumlahKamarDipesan > 1
                            ? () => setState(() => jumlahKamarDipesan--)
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          "$jumlahKamarDipesan",
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        color: Colors.indigo,
                        onPressed: jumlahKamarDipesan < widget.room.stok
                            ? () => setState(() => jumlahKamarDipesan++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // ==================================================================
            // JUMLAH TAMU (DROPDOWN)
            // ==================================================================
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.indigo.withOpacity(0.15)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jumlah Tamu',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Pilih kapasitas tamu',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                  // Dropdown 2 pilihan: harga normal vs +20% surcharge untuk 4 tamu
                  DropdownButton<int>(
                    value: _jumlahTamu,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 2, child: Text('2 Tamu')),
                      DropdownMenuItem(value: 4, child: Text('4 Tamu (+20%)')),
                    ],
                    onChanged: (val) => setState(() => _jumlahTamu = val!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            CustomButton(
              text: "Proses Pemesanan Kamar",
              isLoading: _isLoading,
              onPressed: _handleCreateBooking,
            ),
          ],
        ),
      ),
    );
  }
}