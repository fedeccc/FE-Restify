import 'package:flutter/material.dart';
import 'package:fe_restify/models/booking_model.dart';
import 'package:fe_restify/services/booking_services.dart';
import 'package:fe_restify/services/auth_services.dart';
import 'package:fe_restify/views/login_view.dart';
import 'package:fe_restify/views/admin_room_crud_view.dart';

/// Dashboard admin dengan Tab: Reservasi & Manajemen Kamar (CRUD).
class AdminDashboardView extends StatefulWidget {
  const AdminDashboardView({super.key});

  @override
  State<AdminDashboardView> createState() => _AdminDashboardViewState();
}

class _AdminDashboardViewState extends State<AdminDashboardView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<BookingModel>?> _bookingsFuture;
  bool _loadingAksi = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _muatUlangReservasi();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _muatUlangReservasi() {
    setState(() {
      _bookingsFuture = BookingServices.getBookings();
    });
  }

  Future<void> _logout() async {
    await AuthServices.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginView()),
    );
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

  // Aksi check-in, check-out, refund biasa
  Future<void> _aksi(String jenis, BookingModel b) async {
    setState(() => _loadingAksi = true);
    bool ok = false;
    if (jenis == 'checkin') ok = await BookingServices.adminCheckIn(b.id);
    if (jenis == 'checkout') ok = await BookingServices.adminCheckOut(b.id);
    if (jenis == 'refund') ok = await BookingServices.adminConfirmRefund(b.id);
    setState(() => _loadingAksi = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Berhasil' : 'Gagal memproses'),
        backgroundColor: ok ? Colors.green : Colors.red,
      ),
    );
    if (ok) _muatUlangReservasi();
  }

  // Dialog alokasi kamar fisik — tampilkan daftar unit tersedia lalu admin pilih
  Future<void> _bukaDialogAlokasiKamar(BookingModel b) async {
    setState(() => _loadingAksi = true);
    final List<Map<String, dynamic>>? unitList =
        await BookingServices.getAvailableRooms(b.id);
    setState(() => _loadingAksi = false);

    if (!mounted) return;

    if (unitList == null || unitList.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada unit kamar tersedia untuk tipe ini!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Tampilkan bottom sheet dengan daftar unit kamar yang bisa dipilih
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Unit Kamar untuk Booking #${b.id}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Tipe: ${b.namaKamar} | ${unitList.length} unit tersedia',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              const Divider(height: 20),
              // Daftar unit kamar tersedia
              ...unitList.map((unit) {
                final int unitId = unit['id'] is int ? unit['id'] as int : int.tryParse(unit['id'].toString()) ?? 0;
                final String nomorKamar = unit['nomor_kamar']?.toString() ?? '-';
                return ListTile(
                  leading: const Icon(Icons.king_bed_outlined, color: Colors.indigo),
                  title: Text('Kamar No. $nomorKamar'),
                  subtitle: const Text('Status: Tersedia'),
                  trailing: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx); // Tutup bottom sheet
                      setState(() => _loadingAksi = true);
                      final bool ok = await BookingServices.assignRoom(b.id, unitId);
                      setState(() => _loadingAksi = false);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? 'Kamar $nomorKamar berhasil dialokasikan!'
                              : 'Gagal mengalokasikan kamar'),
                          backgroundColor: ok ? Colors.green : Colors.red,
                        ),
                      );
                      if (ok) _muatUlangReservasi();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
                    child: const Text('Pilih'),
                  ),
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _tabReservasi() {
    return FutureBuilder<List<BookingModel>?>(
      future: _bookingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.indigo));
        }
        if (snapshot.hasError || snapshot.data == null) {
          return const Center(child: Text('Gagal memuat reservasi'));
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return const Center(child: Text('Belum ada reservasi masuk'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final b = list[index];

            // Kondisi tombol berdasarkan status alur bisnis baru
            // Alokasi bisa dilakukan selama belum dapat kamar fisik,
            // baik status pending, confirmed, maupun paid
            final bool belumDialokasikan = !b.sudahDialokasikan &&
                (b.status == 'pending' ||
                 b.status == 'confirmed' ||
                 b.status == 'paid');
            final bool bisaCheckIn = (b.status == 'confirmed' || b.status == 'paid') && b.sudahDialokasikan;
            final bool bisaCheckOut = b.status == 'active';
            final bool bisaRefund = b.status == 'butuh_refund';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header: ID booking + nama tipe kamar
                    Text(
                      '#${b.id} — ${b.namaKamar.isNotEmpty ? b.namaKamar : "Kamar"}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    // Info nomor kamar fisik
                    if (b.sudahDialokasikan)
                      Text(
                        'Unit Kamar No: ${b.tampilNomorKamar}',
                        style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.w600),
                      )
                    else
                      const Text(
                        'Unit Kamar: Belum dialokasikan',
                        style: TextStyle(color: Colors.orange, fontStyle: FontStyle.italic),
                      ),
                    Text('${b.tanggalCheckIn} s/d ${b.tanggalCheckOut}'),
                    Text(_formatRupiah(b.totalHarga)),
                    const SizedBox(height: 6),
                    Text(
                      'Status: ${b.statusLabel}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: b.status == 'butuh_refund'
                            ? Colors.orange
                            : b.status == 'pending'
                                ? Colors.grey
                                : Colors.blue,
                      ),
                    ),

                    // TOMBOL 1: Alokasi Kamar (muncul jika pending & belum dapat kamar)
                    if (belumDialokasikan) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _loadingAksi ? null : () => _bukaDialogAlokasiKamar(b),
                          icon: const Icon(Icons.meeting_room_outlined),
                          label: const Text('Alokasikan Kamar Fisik'),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[700]),
                        ),
                      ),
                    ],

                    // TOMBOL 2: Check-In (muncul jika sudah confirmed/paid & sudah dapat kamar)
                    if (bisaCheckIn) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loadingAksi ? null : () => _aksi('checkin', b),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white),
                          child: const Text('Check-In'),
                        ),
                      ),
                    ],

                    // TOMBOL 3: Check-Out
                    if (bisaCheckOut) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loadingAksi ? null : () => _aksi('checkout', b),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.white),
                          child: const Text('Proses Check-Out'),
                        ),
                      ),
                    ],

                    // TOMBOL 4: Konfirmasi Refund
                    if (bisaRefund) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _loadingAksi ? null : () => _aksi('refund', b),
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.orange[800]),
                          child: const Text('Konfirmasi Refund'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Panel Admin Restify',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.indigo,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.event_note), text: 'Reservasi'),
            Tab(icon: Icon(Icons.hotel), text: 'Manajemen Kamar'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: _logout,
          ),
        ],
      ),
      backgroundColor: Colors.grey[50],
      body: TabBarView(
        controller: _tabController,
        children: [
          _tabReservasi(),
          const AdminRoomCrudView(),
        ],
      ),
    );
  }
}
