// ============================================================================
// FILE: akun_view.dart
// FUNGSI: Halaman Akun & Profil tamu — lihat profil + form edit profil
//
// ALUR KERJA HALAMAN INI:
// 1. Saat halaman dibuka, ambil data profil dari server (GET /api/auth/profile)
// 2. Isi semua field form dengan data yang sudah ada di database
// 3. User edit nama, no HP, NIK KTP sesuai kebutuhan
// 4. Klik "Simpan Perubahan" → kirim PUT ke /api/auth/profile
// 5. Server update tabel pelanggan, lalu kirim balik data terbaru
// 6. Flutter update tampilan nama di layar secara real-time pakai setState
// ============================================================================

import 'package:flutter/material.dart';
import 'package:fe_restify/services/auth_services.dart';
import 'package:fe_restify/views/login_view.dart';

// Warna tema hotel — konsisten di seluruh aplikasi
const Color _kPrimary = Color(0xFF1E3A5F); // Slate Blue gelap
const Color _kAccent  = Color(0xFFF5A623); // Amber Gold

class AkunView extends StatefulWidget {
  const AkunView({super.key});

  @override
  State<AkunView> createState() => _AkunViewState();
}

class _AkunViewState extends State<AkunView> {

  // ── STATE VARIABEL ──────────────────────────────────────────────────────────

  // Data profil yang ditampilkan di header (avatar + nama)
  String _nama  = '';
  String _email = '';

  // Status loading saat ambil data dari server
  bool _sedangMemuat = true;

  // Status loading saat simpan perubahan ke server
  bool _sedangSimpan = false;

  // ── CONTROLLER FORM EDIT PROFIL ─────────────────────────────────────────────
  final TextEditingController _namaCtrl   = TextEditingController();
  final TextEditingController _noHpCtrl   = TextEditingController();
  final TextEditingController _nikCtrl    = TextEditingController();
  final TextEditingController _alamatCtrl = TextEditingController();

  // Kunci form untuk validasi sebelum submit
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  // ── LIFECYCLE ───────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    // Muat data profil dari server saat halaman pertama dibuka
    _muatProfil();
  }

  @override
  void dispose() {
    // Bersihkan semua controller saat halaman ditutup agar tidak memory leak
    _namaCtrl.dispose();
    _noHpCtrl.dispose();
    _nikCtrl.dispose();
    _alamatCtrl.dispose();
    super.dispose();
  }

  // ── FUNGSI MUAT PROFIL ──────────────────────────────────────────────────────

  // Ambil data profil dari server lalu isi ke form dan header
  Future<void> _muatProfil() async {
    setState(() => _sedangMemuat = true);

    // Panggil GET /api/auth/profile — server cari data berdasarkan token JWT
    final Map<String, dynamic>? data = await AuthServices.getProfileFromServer();

    if (!mounted) return;

    if (data != null) {
      // Ambil data profil dari nested object 'pelanggan' di response
      final Map<String, dynamic>? profil =
          data['pelanggan'] as Map<String, dynamic>?;

      // Isi variabel tampilan header
      setState(() {
        _nama  = profil?['nama']?.toString()  ?? data['email']?.toString() ?? 'Tamu Hotel';
        _email = data['email']?.toString()    ?? '';
        _sedangMemuat = false;
      });

      // Isi field form dengan data yang sudah ada di database
      _namaCtrl.text   = profil?['nama']?.toString()    ?? '';
      _noHpCtrl.text   = profil?['no_hp']?.toString()   ?? '';
      _nikCtrl.text    = profil?['nik_ktp']?.toString()  ?? '';
      _alamatCtrl.text = profil?['alamat']?.toString()  ?? '';
    } else {
      // Gagal ambil dari server — coba dari SharedPreferences sebagai fallback
      setState(() {
        _sedangMemuat = false;
      });
    }
  }

  // ── FUNGSI SIMPAN PROFIL ────────────────────────────────────────────────────

  // Validasi form → kirim PUT ke server → update tampilan nama secara real-time
  Future<void> _simpanProfil() async {
    // Cek semua field wajib sudah diisi dengan benar
    if (!_formKey.currentState!.validate()) return;

    setState(() => _sedangSimpan = true);

    // Kirim data profil baru ke server via PUT /api/auth/profile
    // AuthServices.updateProfile akan otomatis update SharedPreferences juga
    final String? error = await AuthServices.updateProfile(
      nama:    _namaCtrl.text.trim(),
      noHp:    _noHpCtrl.text.trim(),
      nikKtp:  _nikCtrl.text.trim(),
      alamat:  _alamatCtrl.text.trim(),
    );

    setState(() => _sedangSimpan = false);
    if (!mounted) return;

    if (error == null) {
      // Berhasil — update nama di header secara real-time pakai setState
      setState(() {
        _nama = _namaCtrl.text.trim();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      // Gagal — tampilkan pesan error dari server
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── FUNGSI LOGOUT ───────────────────────────────────────────────────────────

  Future<void> _logout() async {
    // Hapus token dan data sesi dari SharedPreferences
    await AuthServices.logout();
    if (!mounted) return;
    // Kembali ke halaman login dan hapus semua halaman sebelumnya dari stack
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginView()),
    );
  }

  // ── BUILD UI ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        title: const Text(
          'Akun Saya',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: _kPrimary,
        elevation: 0,
        automaticallyImplyLeading: false, // tidak ada tombol back karena ini tab navbar
      ),
      body: _sedangMemuat
          // Tampilkan spinner saat data sedang dimuat dari server
          ? const Center(child: CircularProgressIndicator(color: _kPrimary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const SizedBox(height: 8),

                  // ── HEADER PROFIL (Avatar + Nama + Email) ──────────────
                  _buildHeaderProfil(),
                  const SizedBox(height: 24),

                  // ── FORM EDIT PROFIL ───────────────────────────────────
                  _buildFormEditProfil(),
                  const SizedBox(height: 20),

                  // ── TOMBOL LOGOUT ──────────────────────────────────────
                  _buildTombolLogout(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  // ── WIDGET HEADER PROFIL ────────────────────────────────────────────────────

  Widget _buildHeaderProfil() {
    return Column(
      children: [
        // Avatar lingkaran dengan inisial nama
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _kPrimary,
            boxShadow: [
              BoxShadow(
                color: _kPrimary.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Text(
              // Ambil huruf pertama nama sebagai inisial avatar
              _nama.isNotEmpty ? _nama[0].toUpperCase() : 'T',
              style: const TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Nama user (diupdate real-time saat simpan berhasil)
        Text(
          _nama.isNotEmpty ? _nama : 'Tamu Hotel',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _kPrimary,
          ),
        ),
        const SizedBox(height: 4),

        // Email user
        Text(
          _email,
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 8),

        // Badge "Tamu Hotel"
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: _kAccent.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _kAccent.withOpacity(0.4)),
          ),
          child: const Text(
            '🏨  Tamu Hotel',
            style: TextStyle(
              fontSize: 12,
              color: _kPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ── WIDGET FORM EDIT PROFIL ─────────────────────────────────────────────────

  Widget _buildFormEditProfil() {
    return Card(
      elevation: 3,
      shadowColor: _kPrimary.withOpacity(0.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Judul section form
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: _kPrimary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.edit_note, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Lengkapi Profil',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _kPrimary,
                        ),
                      ),
                      Text(
                        'Data ini dibutuhkan untuk proses check-in',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),

              // ── INPUT NAMA LENGKAP ─────────────────────────────────
              _buildField(
                controller: _namaCtrl,
                label: 'Nama Lengkap *',
                hint: 'Sesuai KTP',
                icon: Icons.person_outline,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama wajib diisi' : null,
              ),
              const SizedBox(height: 12),

              // ── INPUT NOMOR HP ─────────────────────────────────────
              _buildField(
                controller: _noHpCtrl,
                label: 'Nomor HP / WhatsApp',
                hint: 'Contoh: 08123456789',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),

              // ── INPUT NIK KTP ──────────────────────────────────────
              _buildField(
                controller: _nikCtrl,
                label: 'Nomor NIK / KTP',
                hint: '16 digit nomor KTP',
                icon: Icons.badge_outlined,
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null; // opsional
                  if (v.trim().length != 16) return 'NIK harus 16 digit';
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // ── INPUT ALAMAT ───────────────────────────────────────
              _buildField(
                controller: _alamatCtrl,
                label: 'Alamat Lengkap',
                hint: 'Jl. Contoh No. 1, Kota',
                icon: Icons.location_on_outlined,
                maxLines: 2,
              ),
              const SizedBox(height: 18),

              // ── TOMBOL SIMPAN PERUBAHAN ────────────────────────────
              ElevatedButton.icon(
                onPressed: _sedangSimpan ? null : _simpanProfil,
                icon: _sedangSimpan
                    ? const SizedBox(
                        height: 18, width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  _sedangSimpan ? 'Menyimpan...' : 'Simpan Perubahan',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── WIDGET TOMBOL LOGOUT ────────────────────────────────────────────────────

  Widget _buildTombolLogout() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout_rounded, color: Colors.red),
        label: const Text(
          'Keluar dari Akun',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: Colors.red,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.red),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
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
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.withOpacity(0.6), fontSize: 12),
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
}
