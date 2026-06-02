// ============================================================================
// FILE: booking_model.dart
// FUNGSI: Model data booking dari API backend (skema 3NF dengan alokasi kamar admin)
// ============================================================================

class BookingModel {
  final int id;
  final int roomTypeId;
  final int roomId;
  final int totalHarga;
  final String namaKamar;
  final String nomorKamar;      // nomor kamar pertama (room_id)
  final String nomorKamarList;  // semua nomor kamar jika pesan lebih dari 1 (misal "101,102,103")
  final String tanggalCheckIn;
  final String tanggalCheckOut;
  final String status;
  final String tipeTarif;
  final String metodeBayar;

  BookingModel({
    required this.id,
    required this.roomTypeId,
    required this.roomId,
    required this.totalHarga,
    required this.namaKamar,
    required this.nomorKamar,
    required this.nomorKamarList,
    required this.tanggalCheckIn,
    required this.tanggalCheckOut,
    required this.status,
    required this.tipeTarif,
    required this.metodeBayar,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    // Ambil nama tipe kamar dari nested roomType atau field langsung
    String namaKamar = 'Kamar';
    if (json['roomType'] != null && json['roomType'] is Map) {
      namaKamar = json['roomType']['nama_tipe']?.toString() ?? 'Kamar';
    } else if (json['nama_tipe'] != null) {
      namaKamar = json['nama_tipe'].toString();
    } else if (json['room'] != null && json['room'] is Map) {
      namaKamar = json['room']['nama_kamar']?.toString() ?? 'Kamar';
    }

    // Ambil nomor kamar pertama dari nested room
    String nomorKamar = '';
    if (json['room'] != null && json['room'] is Map) {
      nomorKamar = json['room']['nomor_kamar']?.toString() ?? '';
    }

    // Ambil daftar semua nomor kamar (untuk booking multi-unit)
    // Format dari backend: "101,102,103"
    final String nomorKamarList = json['nomor_kamar_list']?.toString() ?? '';

    int parseInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      return int.tryParse(val.toString()) ?? 0;
    }

    return BookingModel(
      id:              parseInt(json['id']),
      roomTypeId:      parseInt(json['room_type_id']),
      roomId:          parseInt(json['room_id']),
      totalHarga:      parseInt(json['total_harga']),
      namaKamar:       namaKamar,
      nomorKamar:      nomorKamar,
      nomorKamarList:  nomorKamarList,
      tanggalCheckIn:  json['tanggal_check_in']?.toString() ?? '',
      tanggalCheckOut: json['tanggal_check_out']?.toString() ?? '',
      status:          json['status']?.toString() ?? 'pending',
      tipeTarif:       json['tipe_tarif']?.toString() ?? 'basic',
      metodeBayar:     json['metode_bayar']?.toString() ?? 'qr',
    );
  }

  bool get isQr       => metodeBayar == 'qr';
  bool get isFlexible => tipeTarif == 'flexible';
  bool get belumCheckIn => status == 'pending' || status == 'confirmed' || status == 'paid';
  bool get sudahDialokasikan => roomId > 0;

  // Tampilkan semua nomor kamar jika ada, fallback ke nomorKamar tunggal
  String get tampilNomorKamar {
    if (nomorKamarList.isNotEmpty) return nomorKamarList; // "101,102,103"
    if (nomorKamar.isNotEmpty) return nomorKamar;
    return '';
  }

  String get statusLabel {
    switch (status) {
      case 'pending':      return 'Menunggu Alokasi Kamar';
      case 'confirmed':    return 'Kamar Dialokasikan';
      case 'paid':         return 'Sudah Dibayar';
      case 'active':       return 'Sedang Menginap';
      case 'completed':    return 'Selesai';
      case 'cancelled':    return 'Dibatalkan';
      case 'butuh_refund': return 'Menunggu Refund';
      case 'refunded':     return 'Sudah Direfund';
      default:             return status.toUpperCase();
    }
  }
}
