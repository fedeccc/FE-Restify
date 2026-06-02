// ============================================================================
// FILE: home_view.dart
// FUNGSI: Tab Katalog Kamar — menampilkan daftar tipe kamar yang tersedia
//
// Halaman ini adalah salah satu tab di UserDashboardView (index 0).
// Tidak punya AppBar sendiri karena sudah diurus oleh Scaffold di UserDashboardView.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:fe_restify/models/room_model.dart';
import 'package:fe_restify/services/room_services.dart';
import 'package:fe_restify/widgets/room_card.dart';

// Warna tema hotel
const Color _kPrimary = Color(0xFF1E3A5F);
const Color _kAccent  = Color(0xFFF5A623);

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {

  // Variabel Future untuk menyimpan hasil pemanggilan API katalog kamar
  // Disimpan di sini agar tidak dipanggil ulang setiap kali widget di-rebuild
  late Future<List<RoomModel>?> _roomsFuture;

  @override
  void initState() {
    super.initState();
    // Panggil API satu kali saat halaman pertama dibuka
    _roomsFuture = RoomServices.getRooms();
  }

  // Fungsi untuk muat ulang data (pull-to-refresh)
  Future<void> _muatUlang() async {
    setState(() {
      _roomsFuture = RoomServices.getRooms();
    });
  }

  // Ubah angka jadi format Rupiah: 500000 → "Rp 500.000"
  String _formatRupiah(int harga) {
    final String s = harga.toString();
    final StringBuffer buf = StringBuffer();
    int c = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      c++;
      if (c % 3 == 0 && i != 0) buf.write('.');
    }
    return 'Rp ${buf.toString().split('').reversed.join('')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),

      // AppBar katalog dengan desain premium
      appBar: AppBar(
        automaticallyImplyLeading: false, // tidak ada tombol back karena ini tab navbar
        backgroundColor: _kPrimary,
        elevation: 0,
        title: Row(
          children: [
            // Logo hotel kecil di sebelah judul
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _kAccent.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.hotel, color: _kAccent, size: 18),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Restify Hotel',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Temukan kamar terbaik untuk Anda',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
          ],
        ),
      ),

      // Body: FutureBuilder untuk tampilkan data sesuai status API
      body: RefreshIndicator(
        // Pull-to-refresh: tarik ke bawah untuk muat ulang data kamar
        onRefresh: _muatUlang,
        color: _kPrimary,
        child: FutureBuilder<List<RoomModel>?>(
          future: _roomsFuture,
          builder: (context, snapshot) {

            // STATUS 1: Masih loading — tampilkan spinner
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: _kPrimary),
                    SizedBox(height: 12),
                    Text('Memuat katalog kamar...', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }

            // STATUS 2: Error atau data null — tampilkan pesan error
            if (snapshot.hasError || snapshot.data == null) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 56, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    const Text(
                      'Gagal memuat data kamar',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _muatUlang,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              );
            }

            final List<RoomModel> rooms = snapshot.data!;

            // STATUS 3: Data kosong — tidak ada kamar
            if (rooms.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.hotel_class_outlined, size: 64, color: _kPrimary),
                    SizedBox(height: 12),
                    Text(
                      'Belum ada kamar tersedia',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey),
                    ),
                  ],
                ),
              );
            }

            // STATUS 4: Data ada — tampilkan daftar kartu kamar
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              itemCount: rooms.length,
              itemBuilder: (context, index) {
                return RoomCard(
                  room: rooms[index],
                  formatRupiah: _formatRupiah,
                );
              },
            );
          },
        ),
      ),
    );
  }
}
