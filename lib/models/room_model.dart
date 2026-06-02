// ============================================================================
// FILE: room_model.dart
// DEPARTEMEN: MODELS / MODEL DATA
// FUNGSI: Memetakan struktur data JSON dari database server menjadi objek Dart (Type-Safe)
// ============================================================================

/// Kelas [TipeKamarModel] menampung data klasifikasi/tipe kamar hotel (spesifikasi harga, kapasitas, deskripsi, foto).
/// Ini dibuat khusus untuk mendukung struktur database baru yang memisahkan unit kamar fisik dengan tipe kamarnya.
class TipeKamarModel {
  /// ID Unik dari tipe kamar
  final int id;

  /// Nama tipe kamar (seperti Deluxe, Suite, Standard)
  final String namaTipe;

  /// Deskripsi atau rincian fasilitas tipe kamar
  final String deskripsi;

  /// Tarif biaya sewa per malam tipe kamar ini
  final int harga;

  /// Kapasitas maksimum jumlah tamu dalam kamar
  final int kapasitas;

  /// Nama berkas foto tipe kamar yang terunggah di database
  final String fotoTipe;

  /// Constructor untuk [TipeKamarModel]
  TipeKamarModel({
    required this.id,
    required this.namaTipe,
    required this.deskripsi,
    required this.harga,
    required this.kapasitas,
    required this.fotoTipe,
  });

  /// Factory untuk memetakan JSON bertipe Map ke objek [TipeKamarModel] secara aman (Null Safety)
  factory TipeKamarModel.fromJson(Map<String, dynamic> json) {
    return TipeKamarModel(
      // Konversi ID tipe secara aman
      id: json['id'] is int 
          ? json['id'] as int 
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      
      // Memetakan nama tipe kamar
      namaTipe: (json['nama_tipe'] ?? json['namaTipe'] ?? '').toString(),
      
      // Memetakan deskripsi tipe
      deskripsi: (json['deskripsi'] ?? json['fasilitas'] ?? '').toString(),
      
      // Konversi harga tipe secara aman ke integer
      harga: json['harga'] is int 
          ? json['harga'] as int 
          : int.tryParse(json['harga']?.toString() ?? '') ?? 0,
      
      // Konversi kapasitas tipe secara aman ke integer
      kapasitas: json['kapasitas'] is int 
          ? json['kapasitas'] as int 
          : int.tryParse(json['kapasitas']?.toString() ?? '') ?? 2,
      
      // Memetakan nama file foto tipe
      fotoTipe: (json['foto_tipe'] ?? json['foto_kamar'] ?? '').toString(),
    );
  }
}

/// Kelas [RoomModel] menampung seluruh informasi mengenai unit kamar hotel fisik terintegrasi tipe kamar.
class RoomModel {
  /// ID Unik dari unit kamar
  final int id;

  /// Nomor fisik kamar hotel (misalnya: "101", "302")
  final String nomorKamar;

  /// Status ketersediaan kamar
  final String status;

  /// Stok kamar yang tersedia (biasanya bernilai 1 jika tersedia, 0 jika terisi)
  final int stok;
  
  /// Properti objek relasi tipe_kamar baru sesuai database 6 tabel 3NF
  final TipeKamarModel tipeKamar;

  /// Constructor utama [RoomModel]
  RoomModel({
    required this.id,
    required this.nomorKamar,
    required this.status,
    required this.stok,
    required this.tipeKamar,
  });

  /// Factory Constructor [RoomModel.fromJson] memetakan JSON kamar sekaligus relasi tipe kamarnya secara dinamis
  factory RoomModel.fromJson(Map<String, dynamic> json) {
    // Membaca key 'stok' secara aman dengan fallback default 0
    final dynamic rawStok = json['stok'] ?? json['stock'];
    final int stokKamar = rawStok is int 
        ? rawStok 
        : int.tryParse(rawStok?.toString() ?? '') ?? 0;

    // Membaca key 'roomType' atau 'room_type' atau 'tipe_kamar' hasil join dari backend Express
    final Map<String, dynamic> tipeKamarJson = (json['roomType'] ?? 
                                                json['room_type'] ?? 
                                                json['tipe_kamar'] ?? 
                                                <String, dynamic>{}) as Map<String, dynamic>;
    
    // Inisialisasi objek TipeKamarModel menggunakan data join di atas
    final TipeKamarModel tipeKamarObj = TipeKamarModel.fromJson(tipeKamarJson);

    return RoomModel(
      // Parsing ID kamar secara aman
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,

      // Memetakan nomor kamar
      nomorKamar: (json['nomor_kamar'] ?? json['nama_kamar'] ?? '').toString(),

      // Mengisi stok unit kamar
      stok: stokKamar,
      
      // Mengisi status ketersediaan secara dinamis
      status: json['status_kamar'] ?? json['status'] ?? (stokKamar > 0 ? 'tersedia' : 'habis'),
      
      // Memetakan objek relasi tipe_kamar baru
      tipeKamar: tipeKamarObj,
    );
  }
}