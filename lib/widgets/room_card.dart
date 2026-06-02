// ============================================================================
// FILE: room_card.dart
// FUNGSI: Kartu katalog kamar hotel dengan desain premium
// ============================================================================

import 'package:flutter/material.dart';
import 'package:fe_restify/config/api.config.dart';
import 'package:fe_restify/models/room_model.dart';
import 'package:fe_restify/views/booking_view.dart';

// Warna tema hotel — konsisten di seluruh aplikasi
const Color _kPrimary = Color(0xFF1E3A5F); // Slate Blue gelap
const Color _kAccent  = Color(0xFFF5A623); // Amber Gold

class RoomCard extends StatelessWidget {
  final RoomModel room;
  final String Function(int) formatRupiah;

  const RoomCard({
    super.key,
    required this.room,
    required this.formatRupiah,
  });

  // Cek apakah kamar masih tersedia (stok > 0)
  bool get _tersedia => room.stok > 0;

  // Buat URL foto kamar dari nama file yang disimpan di database
  String get _urlFoto => Apiconfig.fotoKamarUrl(
    room.tipeKamar.fotoTipe.isNotEmpty ? room.tipeKamar.fotoTipe : null,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      // Shadow lembut agar card terlihat melayang
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _kPrimary.withOpacity(0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        // Pojok melengkung untuk seluruh card
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── BAGIAN FOTO + BADGE ──────────────────────────────────
            _buildFotoSection(),

            // ── BAGIAN INFO KAMAR ────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // Nama tipe kamar
                  Text(
                    room.tipeKamar.namaTipe,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _kPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Deskripsi kamar — diambil dari field room.tipeKamar.deskripsi
                  // yang berasal dari kolom 'deskripsi' di tabel room_types database.
                  // maxLines: 2 + ellipsis agar tidak merusak layout jika terlalu panjang
                  Text(
                    room.tipeKamar.deskripsi.isNotEmpty
                        ? room.tipeKamar.deskripsi        // data dinamis dari backend
                        : 'Kamar nyaman dengan fasilitas lengkap', // fallback kalau kosong
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis, // teks panjang dipotong "..."
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Deretan ikon fasilitas kecil
                  _buildFasilitasIkon(),
                  const SizedBox(height: 10),

                  Divider(height: 1, color: Colors.grey.shade200),
                  const SizedBox(height: 10),

                  // Baris bawah: harga + tombol pesan
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [

                      // Kolom harga
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mulai dari',
                              style: TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                            // Harga dengan warna Amber Gold mencolok
                            Text(
                              formatRupiah(room.tipeKamar.harga),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: _kAccent,
                              ),
                            ),
                            const Text(
                              '/ malam',
                              style: TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),

                      // Tombol Pesan Sekarang
                      ElevatedButton(
                        onPressed: _tersedia
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BookingView(room: room),
                                  ),
                                );
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _tersedia ? _kPrimary : Colors.grey.shade300,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: _tersedia ? 2 : 0,
                        ),
                        child: Text(
                          _tersedia ? 'Pesan Sekarang' : 'Penuh',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: _tersedia ? Colors.white : Colors.grey.shade500,
                          ),
                        ),
                      ),

                    ],
                  ),
                ],
              ),
            ),

          ],
        ),
      ),
    );
  }

  // ── WIDGET FOTO + BADGE ────────────────────────────────────────────────────

  Widget _buildFotoSection() {
    // AspectRatio 16:9 → tinggi foto selalu proporsional, tidak tergantung ukuran layar
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [

          // FOTO UTAMA
          // ClipRRect memotong pojok atas melengkung agar senada dengan card
          // fit: BoxFit.cover → foto tidak gepeng karena dipotong proporsional,
          // bukan ditekan. Foto mengisi kotak dan sisi berlebih dipotong rapi.
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: _urlFoto.isNotEmpty
                ? Image.network(
                    _urlFoto,
                    fit: BoxFit.cover, // proporsional, tidak gepeng
                    width: double.infinity,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: const Color(0xFFE8EEF7),
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: _kPrimary,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (_, __, ___) => _fotoFallback(),
                  )
                : _fotoFallback(),
          ),

          // Overlay gradien gelap di bawah foto agar badge terbaca
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 60,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.45),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Badge stok di pojok kanan atas
          Positioned(
            top: 10,
            right: 10,
            child: _buildBadgeStok(),
          ),

          // Badge kapasitas di pojok kiri atas
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_outline, color: Colors.white, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    '${room.tipeKamar.kapasitas} Tamu',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

        ],
      ),
    );
  }

  // ── BADGE STOK ─────────────────────────────────────────────────────────────

  // Hijau jika masih tersedia, merah jika penuh
  Widget _buildBadgeStok() {
    final Color warnaBadge = _tersedia ? const Color(0xFF00897B) : Colors.red[700]!;
    final String teksBadge = _tersedia
        ? 'Tersedia ${room.stok} Kamar'
        : 'Kamar Penuh';
    final IconData ikonBadge = _tersedia
        ? Icons.check_circle_outline
        : Icons.cancel_outlined;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: warnaBadge,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikonBadge, color: Colors.white, size: 12),
          const SizedBox(width: 4),
          Text(
            teksBadge,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ── IKON FASILITAS ─────────────────────────────────────────────────────────

  Widget _buildFasilitasIkon() {
    final List<Map<String, dynamic>> fasilitas = [
      {'icon': Icons.wifi_rounded,      'label': 'Wi-Fi'},
      {'icon': Icons.king_bed_outlined, 'label': 'King Bed'},
      {'icon': Icons.ac_unit_rounded,   'label': 'AC'},
      {'icon': Icons.tv_rounded,        'label': 'Smart TV'},
    ];

    return Row(
      children: fasilitas.map((f) {
        return Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                f['icon'] as IconData,
                size: 14,
                color: _kPrimary.withOpacity(0.7),
              ),
              const SizedBox(width: 3),
              Text(
                f['label'] as String,
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ── FOTO FALLBACK ──────────────────────────────────────────────────────────

  // Placeholder jika foto tidak ada atau gagal dimuat dari server
  Widget _fotoFallback() {
    return Container(
      color: const Color(0xFFE8EEF7),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hotel_rounded, size: 52, color: _kPrimary.withOpacity(0.35)),
          const SizedBox(height: 8),
          Text(
            room.tipeKamar.namaTipe,
            style: TextStyle(
              color: _kPrimary.withOpacity(0.45),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
