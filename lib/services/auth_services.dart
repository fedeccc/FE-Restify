// Import package bawaan Dart 'convert' untuk memproses encoding/decoding data JSON (mengubah Map ke String JSON atau sebaliknya)
import 'dart:convert';

// Import package 'http' sebagai library utama untuk melakukan koneksi jaringan / request HTTP API (di-alias kan sebagai 'http')
import 'package:http/http.dart' as http;

// Import package 'shared_preferences' untuk mengakses penyimpanan lokal persisten di memori internal HP (Local Storage)
import 'package:shared_preferences/shared_preferences.dart';

// Import file konfigurasi API kita untuk memanggil alamat Base URL server yang sudah didefinisikan sebelumnya
import 'package:fe_restify/config/api.config.dart';

/// Kelas [AuthServices] berfungsi sebagai lapisan Layanan (Service Layer) yang menangani 
/// seluruh logika otentikasi (Authentication) aplikasi, seperti Login, Ambil Token, dan Logout.
/// 
/// Pendekatan ini memisahkan logika bisnis (Business Logic) dari antarmuka pengguna (UI/View) 
/// sesuai dengan prinsip Clean Architecture / MVC sederhana.
class AuthServices {
  
  /// Fungsi [login] digunakan untuk mengirimkan data kredensial user ke backend server.
  /// 
  /// Parameter:
  /// - [email]: Teks alamat email pengguna (tipe data non-nullable [String]).
  /// - [password]: Teks kata sandi pengguna (tipe data non-nullable [String]).
  /// 
  /// Mengembalikan nilai [Future<bool>] yang menandakan proses login asinkronus:
  /// - `true` jika login berhasil dan token berhasil disimpan di memori HP.
  /// - `false` jika login gagal atau terjadi error jaringan.
  static Future<bool> login(String email, String password) async {
    // Memulai blok 'try' untuk menangani deteksi error (penanganan exception/catch error) agar aplikasi tidak crash jika koneksi gagal
    try {
      // Mengubah String alamat URL API login menjadi objek [Uri] yang dipahami oleh package http
      final Uri url = Uri.parse("${Apiconfig.baseUrl}/auth/login");

      // Menyiapkan headers permintaan HTTP POST untuk memberitahu server bahwa data yang dikirimkan berformat JSON
      final Map<String, String> headers = {
        'Content-Type': 'application/json', // Menentukan jenis konten yang dikirim adalah format JSON
      };

      // Mengubah Map data input menjadi format String JSON (serialization/encoding) agar bisa dikirim melalui jaringan internet
      final String jsonBody = jsonEncode({
        'email': email,       // Memasukkan email dari input parameter
        'password': password, // Memasukkan password dari input parameter
      });

      // Melakukan panggilan HTTP POST asinkronus ke server dengan menyertakan URL, Headers, dan Body JSON yang telah kita siapkan
      final http.Response response = await http.post(
        url,             // Parameter pertama: Alamat endpoint API
        headers: headers, // Parameter kedua: Pengaturan header
        body: jsonBody,   // Parameter ketiga: Isi data JSON yang dikirim
      );

      // Mengecek apakah respon yang diterima dari server memiliki status kode 200 (OK / Sukses)
      if (response.statusCode == 200) {
        // Melakukan konversi string respon JSON dari server menjadi tipe data Map Dart (deserialization/decoding)
        final Map<String, dynamic> responseData = jsonDecode(response.body);

        // Memeriksa apakah status sukses pada JSON bernilai true dan data payload tidak bernilai null (dukungan Null Safety)
        if (responseData['success'] == true && responseData['data'] != null) {
          
          // Mengambil nilai token JWT (JSON Web Token) dari dalam Map data respon server
          final String token = responseData['data']['token'];

          // Nama ada di 'profil.nama', bukan 'user.nama' (sesuai struktur response authController)
          final String name = responseData['data']['profil']?['nama']?.toString() ?? 'Pengguna';

          // Mengambil role user (admin atau user) untuk routing halaman setelah login
          final String role = responseData['data']['user']['role']?.toString() ?? 'user';

          // Memanggil dan menunggu (await) pembuatan atau pengambilan instance tunggal (Singleton) SharedPreferences di HP
          final SharedPreferences prefs = await SharedPreferences.getInstance();

          // Menyimpan string token ke dalam memori lokal HP secara permanen dengan kata kunci kunci (key) "token"
          await prefs.setString("token", token);

          // Menyimpan string nama user ke dalam memori lokal HP secara permanen dengan kata kunci kunci (key) "name"
          await prefs.setString("name", name);

          // Menyimpan role agar aplikasi tahu harus buka dashboard admin atau katalog tamu
          await prefs.setString("role", role);

          // Mengembalikan nilai true yang menunjukkan proses login dan penyimpanan data ke HP sukses 100%
          return true;
        }
      }

      // Jika kode status bukan 200 atau respon API menyatakan gagal, maka kembalikan nilai false
      return false;
      
    } catch (e) {
      // Blok catch menangani error yang tidak terduga seperti server mati, tidak ada kuota internet, dll.
      // Kita kembalikan nilai false sebagai bentuk pengamanan sistem agar aplikasi tidak error
      return false;
    }
  }

  /// Fungsi [getToken] digunakan untuk mengambil token JWT yang tersimpan di dalam memori HP.
  /// 
  /// Fungsi ini sangat berguna untuk melakukan auto-login (memeriksa sesi aktif saat aplikasi pertama kali dibuka)
  /// atau menyisipkan token ke header request API lainnya.
  /// 
  /// Mengembalikan nilai [Future<String?>] dengan tanda tanya `?` (Null Safety) yang berarti:
  /// - Mengembalikan data [String] berisi token jika data ada.
  /// - Mengembalikan nilai `null` jika tidak ada token yang tersimpan di memori HP.
  static Future<String?> getToken() async {
    // Memulai blok 'try' untuk mencegah aplikasi crash jika pembacaan memori lokal mengalami gangguan
    try {
      // Memanggil instansiasi / objek koneksi ke SharedPreferences di HP secara asinkronus
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      // Membaca data string dari penyimpanan HP berdasarkan key "token" dan menyimpannya di variabel lokal
      final String? token = prefs.getString("token");

      // Mengembalikan nilai token (bisa berupa String token, atau null jika belum pernah melakukan login)
      return token;
      
    } catch (e) {
      // Jika terjadi kesalahan pembacaan memori HP, kembalikan nilai null agar aplikasi tetap aman berjalan
      return null;
    }
  }

  /// Fungsi [logout] digunakan untuk menghapus sesi pengguna saat keluar dari aplikasi.
  /// 
  /// Fungsi ini akan membersihkan data kredensial yang tersimpan di memori lokal HP, 
  /// sehingga ketika pengguna membuka aplikasi lagi, mereka harus login kembali.
  /// 
  /// Mengembalikan nilai [Future<void>], artinya fungsi ini tidak mengembalikan data apa pun (hanya menjalankan aksi).
  /// Mengambil role user yang tersimpan (admin / user).
  static Future<String> getRole() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getString("role") ?? 'user';
    } catch (_) {
      return 'user';
    }
  }

  // ── AMBIL PROFIL DARI SERVER ──────────────────────────────────────────────
  // Fungsi ini mengirim GET ke /api/auth/profile dengan token JWT di header
  // Server akan cari data pelanggan berdasarkan user_id yang ada di token
  // Return: Map berisi data profil, atau null kalau gagal
  static Future<Map<String, dynamic>?> getProfileFromServer() async {
    try {
      final String? token = await getToken();
      if (token == null) return null;

      final http.Response response = await http.get(
        Uri.parse("${Apiconfig.baseUrl}/auth/profile"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token', // kirim token agar server tahu siapa yang minta
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return data['data'] as Map<String, dynamic>;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── UPDATE PROFIL KE SERVER ───────────────────────────────────────────────
  // Fungsi ini mengirim PUT ke /api/auth/profile dengan data profil baru
  // Server akan update tabel 'pelanggan' berdasarkan user_id dari token JWT
  // Return: null = sukses, String = pesan error
  static Future<String?> updateProfile({
    required String nama,
    required String noHp,
    required String nikKtp,
    String alamat = '',
  }) async {
    try {
      final String? token = await getToken();
      if (token == null) return 'Sesi login habis, silakan login ulang.';

      // Kirim request PUT ke endpoint /api/auth/profile
      final http.Response response = await http.put(
        Uri.parse("${Apiconfig.baseUrl}/auth/profile"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token', // token wajib ada agar server tahu user mana
        },
        // Data profil baru yang akan disimpan ke database
        body: jsonEncode({
          'nama':    nama,
          'no_hp':   noHp,
          'nik_ktp': nikKtp,
          'alamat':  alamat,
        }),
      );

      // Parse respons JSON dari server
      Map<String, dynamic>? body;
      try { body = jsonDecode(response.body) as Map<String, dynamic>; } catch (_) {}

      if (response.statusCode == 200 && body?['success'] == true) {
        // Berhasil — update juga nama yang tersimpan di SharedPreferences HP
        // agar tampilan nama di halaman Akun langsung berubah tanpa perlu login ulang
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('name', nama);
        return null; // null = sukses
      }

      return body?['message']?.toString() ?? 'Gagal memperbarui profil.';
    } catch (e) {
      return 'Koneksi gagal: $e';
    }
  }

  static Future<void> logout() async {
    // Memulai blok 'try' untuk mengantisipasi kesalahan saat melakukan penghapusan data di memori HP
    try {
      // Membuka koneksi asinkronus ke penyimpanan internal HP menggunakan SharedPreferences
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      // Menghapus data token JWT dari penyimpanan lokal HP berdasarkan key "token"
      await prefs.remove("token");

      // Menghapus data nama user dari penyimpanan lokal HP berdasarkan key "name"
      await prefs.remove("name");

      // Menghapus role saat logout agar sesi bersih
      await prefs.remove("role");
      
    } catch (e) {
      // Jika terjadi error saat menghapus data, kita biarkan saja (diabaikan) agar pengguna tidak terganggu
    }
  }
}
