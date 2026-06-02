// ============================================================================
// FILE: admin_room_crud_view.dart
// FUNGSI: Halaman CRUD Tipe Kamar + Auto-Generate Unit Fisik untuk Admin
//
// ALUR KERJA HALAMAN INI:
// 1. Admin mengisi form: nama tipe, deskripsi, harga, stok, nomor awal, foto
// 2. Klik "Simpan" → data dikirim ke backend via multipart request
// 3. Backend simpan tipe kamar, lalu otomatis buat unit fisik (101, 102, 103, dst)
// 4. List unit kamar di bawah form langsung ter-refresh
// ============================================================================

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fe_restify/config/api.config.dart';
import 'package:fe_restify/models/room_model.dart';
import 'package:fe_restify/services/room_services.dart';

// Warna tema hotel: Slate Blue gelap + aksen Amber/Gold
const Color _kPrimary    = Color(0xFF1E3A5F); // Biru tua (slate blue)
const Color _kAccent     = Color(0xFFF5A623); // Amber/gold
const Color _kBg         = Color(0xFFF4F6FA); // Abu-abu sangat muda
const Color _kCardBg     = Colors.white;
const Color _kTextMuted  = Color(0xFF6B7280); // Abu-abu teks

class AdminRoomCrudView extends StatefulWidget {
  const AdminRoomCrudView({super.key});

  @override
  State<AdminRoomCrudView> createState() => _AdminRoomCrudViewState();
}

class _AdminRoomCrudViewState extends State<AdminRoomCrudView> {
  // ── STATE VARIABEL ──────────────────────────────────────────────────────────

  // Daftar unit kamar fisik yang ditampilkan di list bawah
  List<RoomModel> _daftarKamar = [];

  // Daftar tipe kamar untuk dropdown di dialog edit unit
  List<Map<String, dynamic>> _daftarTipe = [];

  // Status loading saat ambil data dari server
  bool _sedangMemuat = true;

  // Status loading saat simpan/hapus data ke server
  bool _sedangSimpan = false;

  // ── CONTROLLER FORM TAMBAH TIPE KAMAR ──────────────────────────────────────
  final TextEditingController _namaTipeCtrl  = TextEditingController();
  final TextEditingController _deskripsiCtrl = TextEditingController();
  final TextEditingController _hargaCtrl     = TextEditingController();
  final TextEditingController _stokAwalCtrl  = TextEditingController(text: '3');
  final TextEditingController _nomorAwalCtrl = TextEditingController(text: '101');

  // Kunci form untuk validasi sebelum submit
  final GlobalKey<FormState> _formTambahKey = GlobalKey<FormState>();

  // File foto yang dipilih admin (null = belum pilih foto)
  XFile?     _fotoBaru;
  Uint8List? _fotoPreviewBytes; // bytes untuk preview gambar di layar

  // ImagePicker: otomatis buka galeri di HP, file explorer di web/laptop
  final ImagePicker _picker = ImagePicker();

  // ── LIFECYCLE ───────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    // Muat data kamar dan tipe kamar saat halaman pertama kali dibuka
    _muatSemuaData();
  }

  @override
  void dispose() {
    // Bersihkan semua controller saat halaman ditutup agar tidak memory leak
    _namaTipeCtrl.dispose();
    _deskripsiCtrl.dispose();
    _hargaCtrl.dispose();
    _stokAwalCtrl.dispose();
    _nomorAwalCtrl.dispose();
    super.dispose();
  }

  // ── FUNGSI MUAT DATA ────────────────────────────────────────────────────────

  // Ambil daftar unit fisik (untuk list) dan daftar tipe (untuk dropdown edit)
  // Keduanya dijalankan bersamaan pakai Future.wait agar lebih cepat
  Future<void> _muatSemuaData() async {
    setState(() => _sedangMemuat = true);
    final results = await Future.wait([
      RoomServices.getRoomUnits(),  // GET /api/rooms/units → list unit fisik
      RoomServices.getRoomTypes(),  // GET /api/rooms/room-types → list tipe
    ]);
    if (!mounted) return;
    setState(() {
      _daftarKamar = (results[0] as List<RoomModel>?) ?? [];
      _daftarTipe  = (results[1] as List<Map<String, dynamic>>?) ?? [];
      _sedangMemuat = false;
    });
  }

  // ── HELPER FORMAT RUPIAH ────────────────────────────────────────────────────

  // Ubah angka integer jadi format Rupiah (misal: 500000 → "Rp 500.000")
  String _formatRupiah(int angka) {
    final String teks = angka.toString();
    final StringBuffer buf = StringBuffer();
    int hitung = 0;
    for (int i = teks.length - 1; i >= 0; i--) {
      buf.write(teks[i]);
      hitung++;
      if (hitung % 3 == 0 && i != 0) buf.write('.');
    }
    return 'Rp ${buf.toString().split('').reversed.join('')}';
  }

  // ── FUNGSI PILIH FOTO ───────────────────────────────────────────────────────

  // Buka galeri HP (di HP) atau file explorer (di web/laptop)
  // ImagePicker otomatis mendeteksi platform yang dipakai
  Future<void> _pilihFoto() async {
    final XFile? file = await _picker.pickImage(
      source: ImageSource.gallery, // galeri di HP, file explorer di web
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (file == null) return; // admin batal pilih foto

    // Baca bytes foto untuk ditampilkan sebagai preview di layar
    final Uint8List bytes = await file.readAsBytes();
    setState(() {
      _fotoBaru = file;
      _fotoPreviewBytes = bytes;
    });
  }

  // ── FUNGSI TAMBAH TIPE KAMAR (CREATE) ──────────────────────────────────────

  // Validasi form → kirim data ke backend → refresh list
  Future<void> _tambahTipeKamar() async {
    // Cek semua field wajib sudah diisi dengan benar
    if (!_formTambahKey.currentState!.validate()) return;

    setState(() => _sedangSimpan = true);

    // Kirim data ke room_services yang akan forward ke backend via multipart
    final String? error = await RoomServices.createRoomAdminWithPhoto(
      namaKamar: _namaTipeCtrl.text.trim(),
      deskripsi: _deskripsiCtrl.text.trim(),
      harga:     int.parse(_hargaCtrl.text.trim()),
      stok:      int.parse(_stokAwalCtrl.text.trim()),
      nomorAwal: int.parse(_nomorAwalCtrl.text.trim()), // nomor kamar pertama
      fotoFile:  _fotoBaru,
    );

    setState(() => _sedangSimpan = false);
    if (!mounted) return;

    if (error == null) {
      // Berhasil — tampilkan notifikasi dan reset form
      final int stok     = int.tryParse(_stokAwalCtrl.text.trim()) ?? 0;
      final int nomorDari = int.tryParse(_nomorAwalCtrl.text.trim()) ?? 101;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Berhasil! $stok unit kamar ($nomorDari–${nomorDari + stok - 1}) dibuat otomatis.',
          ),
          backgroundColor: Colors.green[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Kosongkan semua field form setelah berhasil simpan
      _namaTipeCtrl.clear();
      _deskripsiCtrl.clear();
      _hargaCtrl.clear();
      _stokAwalCtrl.text  = '3';
      _nomorAwalCtrl.text = '101';
      setState(() { _fotoBaru = null; _fotoPreviewBytes = null; });
      // Muat ulang list unit kamar agar data terbaru tampil
      await _muatSemuaData();
    } else {
      // Gagal — tampilkan pesan error dari server
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red[700],
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // ── FUNGSI EDIT UNIT KAMAR (UPDATE) ────────────────────────────────────────

  // Buka dialog edit — admin bisa ganti tipe kamar dan nomor unit fisik
  Future<void> _bukaDialogEdit(RoomModel kamar) async {
    final TextEditingController nomorCtrl = TextEditingController(text: kamar.nomorKamar);

    // Cari ID tipe kamar yang sedang dipakai unit ini untuk pre-select dropdown
    int? tipeIdDipilih;
    for (final tipe in _daftarTipe) {
      final int tipeId = tipe['id'] is int ? tipe['id'] as int : int.tryParse(tipe['id'].toString()) ?? 0;
      if (tipeId == kamar.tipeKamar.id) { tipeIdDipilih = tipeId; break; }
    }

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        // StatefulBuilder diperlukan agar dropdown di dalam dialog bisa setState sendiri
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.edit_note, color: _kPrimary),
              const SizedBox(width: 8),
              const Text('Edit Unit Kamar', style: TextStyle(fontSize: 16)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Dropdown pilih tipe kamar
                Text('Tipe Kamar', style: TextStyle(fontSize: 12, color: _kTextMuted)),
                const SizedBox(height: 4),
                DropdownButtonFormField<int>(
                  value: tipeIdDipilih,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: Icon(Icons.category_outlined, color: _kPrimary),
                  ),
                  hint: const Text('Pilih tipe kamar'),
                  items: _daftarTipe.map((tipe) {
                    final int id = tipe['id'] is int ? tipe['id'] as int : int.tryParse(tipe['id'].toString()) ?? 0;
                    return DropdownMenuItem<int>(value: id, child: Text(tipe['nama_tipe']?.toString() ?? ''));
                  }).toList(),
                  onChanged: (val) => setDialogState(() => tipeIdDipilih = val),
                ),
                const SizedBox(height: 12),
                // Input nomor kamar fisik
                TextFormField(
                  controller: nomorCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nomor Kamar',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    prefixIcon: Icon(Icons.door_front_door_outlined, color: _kPrimary),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                if (tipeIdDipilih == null || nomorCtrl.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Semua field wajib diisi!')),
                  );
                  return;
                }
                setState(() => _sedangSimpan = true);
                final bool ok = await RoomServices.updateRoomAdmin(
                  id: kamar.id, roomTypeId: tipeIdDipilih!, nomorKamar: nomorCtrl.text.trim(),
                );
                setState(() => _sedangSimpan = false);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok ? 'Unit kamar diperbarui!' : 'Gagal update'),
                  backgroundColor: ok ? Colors.green : Colors.red,
                  behavior: SnackBarBehavior.floating,
                ));
                if (ok) await _muatSemuaData();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    nomorCtrl.dispose();
  }

  // ── FUNGSI HAPUS UNIT KAMAR (DELETE) ───────────────────────────────────────

  // Tampilkan dialog konfirmasi sebelum hapus, lalu kirim DELETE ke backend
  Future<void> _hapusKamar(RoomModel kamar) async {
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Hapus Unit Kamar?'),
          ],
        ),
        content: Text(
          'Yakin hapus kamar No. "${kamar.nomorKamar}" (${kamar.tipeKamar.namaTipe})?\n\nAksi ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _sedangSimpan = true);
    final bool ok = await RoomServices.deleteRoomAdmin(kamar.id);
    setState(() => _sedangSimpan = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Kamar No. ${kamar.nomorKamar} berhasil dihapus' : 'Gagal hapus (mungkin masih ada booking aktif)'),
      backgroundColor: ok ? Colors.green : Colors.red,
      behavior: SnackBarBehavior.floating,
    ));
    if (ok) await _muatSemuaData();
  }

  // ── BUILD UI ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kBg, // latar belakang abu-abu muda
      child: Column(
        children: [
          // ── FORM TAMBAH TIPE KAMAR ─────────────────────────────────
          _buildFormTambah(),

          // ── HEADER LIST UNIT KAMAR ─────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Container(
                  width: 4, height: 18,
                  decoration: BoxDecoration(
                    color: _kAccent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Unit Kamar Fisik (${_daftarKamar.length} unit)',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _kPrimary,
                  ),
                ),
              ],
            ),
          ),

          // ── LIST UNIT KAMAR ────────────────────────────────────────
          Expanded(child: _buildListKamar()),
        ],
      ),
    );
  }

  // ── WIDGET FORM TAMBAH ──────────────────────────────────────────────────────

  Widget _buildFormTambah() {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      elevation: 3,
      shadowColor: _kPrimary.withOpacity(0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: _kCardBg,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formTambahKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── JUDUL FORM ─────────────────────────────────────────
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _kPrimary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add_home_work, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tambah Tipe Kamar Baru',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kPrimary)),
                      Text('Unit fisik dibuat otomatis dari nomor awal',
                          style: TextStyle(fontSize: 11, color: _kTextMuted)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),

              // ── NAMA TIPE KAMAR ────────────────────────────────────
              _buildField(
                controller: _namaTipeCtrl,
                label: 'Nama Tipe Kamar',
                hint: 'Contoh: Deluxe Room, Suite Room',
                icon: Icons.hotel_outlined,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama tipe wajib diisi' : null,
              ),
              const SizedBox(height: 10),

              // ── DESKRIPSI ──────────────────────────────────────────
              _buildField(
                controller: _deskripsiCtrl,
                label: 'Deskripsi Fasilitas',
                hint: 'King Bed, AC, Smart TV, Wi-Fi, sarapan gratis...',
                icon: Icons.description_outlined,
                maxLines: 2,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Deskripsi wajib diisi' : null,
              ),
              const SizedBox(height: 10),

              // ── HARGA & KAPASITAS (berdampingan) ───────────────────
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildField(
                      controller: _hargaCtrl,
                      label: 'Harga / Malam (Rp)',
                      hint: '500000',
                      icon: Icons.payments_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Wajib diisi';
                        if (int.tryParse(v.trim()) == null) return 'Harus angka';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── STOK AWAL & NOMOR AWAL (berdampingan) ─────────────
              Row(
                children: [
                  // Stok awal: berapa unit kamar yang dibuat
                  Expanded(
                    child: _buildField(
                      controller: _stokAwalCtrl,
                      label: 'Stok Awal',
                      hint: '3',
                      icon: Icons.meeting_room_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Wajib';
                        final int? n = int.tryParse(v.trim());
                        if (n == null || n < 1 || n > 50) return '1–50';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Nomor awal: nomor kamar pertama yang dibuat
                  Expanded(
                    child: _buildField(
                      controller: _nomorAwalCtrl,
                      label: 'Nomor Kamar Awal',
                      hint: '101',
                      icon: Icons.door_front_door_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Wajib';
                        final int? n = int.tryParse(v.trim());
                        if (n == null || n < 1) return 'Angka positif';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── INFO BOX LOGIKA NOMOR KAMAR ────────────────────────
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _kAccent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _kAccent.withOpacity(0.4)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: _kAccent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        // Tampilkan preview nomor kamar yang akan dibuat secara real-time
                        _buildPreviewNomor(),
                        style: TextStyle(fontSize: 11, color: Colors.brown[700]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── TOMBOL PILIH FOTO ──────────────────────────────────
              OutlinedButton.icon(
                onPressed: _sedangSimpan ? null : _pilihFoto,
                icon: Icon(
                  _fotoBaru == null ? Icons.photo_library_outlined : Icons.check_circle_outline,
                  color: _fotoBaru == null ? _kPrimary : Colors.green,
                ),
                label: Text(
                  _fotoBaru == null ? 'Pilih Foto Kamar (Opsional)' : 'Foto dipilih ✓  (klik untuk ganti)',
                  style: TextStyle(color: _fotoBaru == null ? _kPrimary : Colors.green),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: _fotoBaru == null ? _kPrimary : Colors.green),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),

              // Preview foto jika sudah dipilih
              if (_fotoPreviewBytes != null) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    _fotoPreviewBytes!,
                    height: 130,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // ── TOMBOL SIMPAN ──────────────────────────────────────
              ElevatedButton.icon(
                onPressed: _sedangSimpan ? null : _tambahTipeKamar,
                icon: _sedangSimpan
                    ? const SizedBox(
                        height: 18, width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _sedangSimpan ? 'Menyimpan...' : 'Simpan & Buat Unit Kamar Otomatis',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper: buat teks preview nomor kamar yang akan dibuat
  // Contoh: "Stok 3, mulai 101 → akan buat: 101, 102, 103"
  String _buildPreviewNomor() {
    final int stok   = int.tryParse(_stokAwalCtrl.text.trim()) ?? 0;
    final int nomor  = int.tryParse(_nomorAwalCtrl.text.trim()) ?? 0;
    if (stok < 1 || nomor < 1) return 'Isi stok dan nomor awal untuk melihat preview.';
    final List<String> preview = List.generate(
      stok > 5 ? 5 : stok,
      (i) => '${nomor + i}',
    );
    final String dots = stok > 5 ? ', ...' : '';
    return 'Akan dibuat $stok unit: ${preview.join(', ')}$dots';
  }

  // ── WIDGET HELPER: TextFormField BERDEKORASI ────────────────────────────────

  // Buat TextFormField dengan style konsisten (border rounded, prefixIcon, dll)
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      onChanged: (_) => setState(() {}), // update preview nomor kamar real-time
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: _kTextMuted.withOpacity(0.6), fontSize: 12),
        prefixIcon: Icon(icon, color: _kPrimary, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: _kPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      validator: validator,
    );
  }

  // ── WIDGET LIST UNIT KAMAR ──────────────────────────────────────────────────

  Widget _buildListKamar() {
    if (_sedangMemuat) {
      return const Center(child: CircularProgressIndicator(color: _kPrimary));
    }
    if (_daftarKamar.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.hotel_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 8),
            Text('Belum ada unit kamar', style: TextStyle(color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      itemCount: _daftarKamar.length,
      itemBuilder: (context, index) {
        final RoomModel kamar = _daftarKamar[index];
        final String urlFoto = Apiconfig.fotoKamarUrl(kamar.tipeKamar.fotoTipe);

        // Warna badge status kamar
        final bool tersedia = kamar.status == 'tersedia';
        final Color statusColor = tersedia ? Colors.green : Colors.red;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          elevation: 2,
          shadowColor: _kPrimary.withOpacity(0.08),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          color: _kCardBg,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                // Foto kamar (atau ikon default)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: urlFoto.isNotEmpty
                      ? Image.network(
                          urlFoto,
                          width: 52, height: 52, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _fotoFallback(),
                        )
                      : _fotoFallback(),
                ),
                const SizedBox(width: 12),

                // Info kamar
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'No. ${kamar.nomorKamar}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: _kPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Badge status kamar
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: statusColor.withOpacity(0.4)),
                            ),
                            child: Text(
                              kamar.status,
                              style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        kamar.tipeKamar.namaTipe,
                        style: TextStyle(fontSize: 12, color: _kTextMuted),
                      ),
                      Text(
                        _formatRupiah(kamar.tipeKamar.harga) + '/malam',
                        style: const TextStyle(
                          fontSize: 12,
                          color: _kAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // Tombol edit dan hapus
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      color: _kPrimary,
                      tooltip: 'Edit unit kamar',
                      onPressed: _sedangSimpan ? null : () => _bukaDialogEdit(kamar),
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      color: Colors.red,
                      tooltip: 'Hapus unit kamar',
                      onPressed: _sedangSimpan ? null : () => _hapusKamar(kamar),
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Widget fallback jika foto tidak ada atau gagal load
  Widget _fotoFallback() {
    return Container(
      width: 52, height: 52,
      decoration: BoxDecoration(
        color: _kPrimary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.bed_outlined, color: _kPrimary, size: 28),
    );
  }
}
