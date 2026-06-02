// Import package material bawaan Flutter untuk merancang antarmuka UI berbasis Material Design
import 'package:flutter/material.dart';

// Import kelas AuthServices untuk memanggil fungsi pemrosesan login statis ke REST API
import 'package:fe_restify/services/auth_services.dart';

// Import halaman tamu (katalog) dan halaman admin (resepsionis)
import 'package:fe_restify/views/home_view.dart';
import 'package:fe_restify/views/admin_dashboard_view.dart';
import 'package:fe_restify/views/user_dashboard_view.dart';

/// Kelas [LoginView] adalah widget Stateful (StatefulWidget) yang menyediakan tampilan form login bagi user.
/// 
/// Menggunakan StatefulWidget karena halaman ini memerlukan pengelolaan status (State) lokal yang dinamis,
/// seperti penangkapan teks input secara real-time, penyembunyian sandi, serta kontrol animasi loading.
class LoginView extends StatefulWidget {
  
  /// Constructor konstan [LoginView] untuk memaksimalkan efisiensi rendering widget.
  const LoginView({super.key});

  /// Menginstansiasi dan menghubungkan objek State pengendali untuk [LoginView].
  @override
  State<LoginView> createState() => _LoginViewState();
}

/// Kelas [_LoginViewState] bertugas mengelola siklus hidup, logika event-handling, dan render antarmuka untuk [LoginView].
class _LoginViewState extends State<LoginView> {
  
  // Controller dinamis untuk melacak dan mengambil teks dari TextField Email secara langsung
  final TextEditingController _emailController = TextEditingController();

  // Controller dinamis untuk melacak dan mengambil teks dari TextField Password secara langsung
  final TextEditingController _passwordController = TextEditingController();

  // Penanda boolean state untuk mengaktifkan indikator memuat data (loading spinner) saat tombol ditekan
  bool _isLoading = false;

  /// Metode asinkronus [_handleLogin] memproses validasi masukan lokal dan mengirim request login ke backend.
  Future<void> _handleLogin() async {
    
    // Mengambil string masukan email dan membersihkan spasi tak sengaja di awal/akhir teks (trim)
    final String email = _emailController.text.trim();
    
    // Mengambil string masukan password secara murni (case-sensitive)
    final String password = _passwordController.text;

    // Validasi lokal: Memastikan pengguna tidak mengosongkan kolom input email atau password
    if (email.isEmpty || password.isEmpty) {
      
      // Menampilkan SnackBar peringatan berwarna oranye jika ada input yang masih kosong
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Email dan Password tidak boleh kosong!"), // Pesan error
          backgroundColor: Colors.orange,                          // Warna peringatan
        ),
      );
      
      // Menghentikan eksekusi fungsi agar tidak menembak API server secara sia-sia
      return;
    }

    // Mengubah state '_isLoading' menjadi true untuk memicu animasi loading spinner pada tombol secara interaktif
    setState(() {
      _isLoading = true;
    });

    // Menghubungi REST API server melalui AuthServices.login secara asinkronus (await) dengan parameter input user
    final bool success = await AuthServices.login(email, password);

    // Mengubah kembali state '_isLoading' menjadi false karena respon API telah selesai diterima
    setState(() {
      _isLoading = false;
    });

    // Keamanan Null Safety: Memastikan context Flutter masih valid (mounted) sebelum melakukan navigasi atau SnackBar
    if (!mounted) return;

    // Evaluasi status keberhasilan login yang dikembalikan oleh AuthServices
    if (success) {
      
      // Menampilkan SnackBar sukses berwarna hijau jika login berhasil
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Login Berhasil!"), // Pesan sukses
          backgroundColor: Colors.green,    // Warna sukses
        ),
      );

      // Membaca role dari SharedPreferences untuk menentukan halaman tujuan setelah login
      final String role = await AuthServices.getRole();
      if (!mounted) return;

      // Admin/resepsionis diarahkan ke dashboard reservasi, tamu ke dashboard dengan navbar
      final Widget halamanTujuan = role == 'admin'
          ? const AdminDashboardView()
          : const UserDashboardView();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => halamanTujuan),
      );
      
    } else {
      
      // Menampilkan SnackBar kesalahan berwarna merah jika email/password salah atau server mengembalikan non-200
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Email atau Password Salah!"), // Pesan kegagalan
          backgroundColor: Colors.red,                 // Warna kegagalan
        ),
      );
    }
  }

  /// Siklus hidup [dispose] digunakan untuk membersihkan (garbage collection) objek-objek controller dari memori HP.
  @override
  void dispose() {
    
    // Menghapus controller email untuk mencegah kebocoran memori (memory leaks)
    _emailController.dispose();
    
    // Menghapus controller password
    _passwordController.dispose();
    
    // Memanggil fungsi dispose bawaan kelas induk
    super.dispose();
  }

  /// Fungsi [build] merancang pohon widget UI untuk halaman login.
  @override
  Widget build(BuildContext context) {
    
    // Scaffold menyediakan struktur visual dasar halaman seperti latar belakang, body, dan AppBar
    return Scaffold(
      
      // Memberikan warna latar belakang abu-abu sangat muda yang modern dan minimalis
      backgroundColor: Colors.grey[100],
      
      // Membungkus body dengan Center agar form login berada tepat di tengah layar secara horizontal dan vertikal
      body: Center(
        
        // Membungkus form dengan SingleChildScrollView agar tampilan tetap responsif dan tidak error overflow saat keyboard muncul
        child: SingleChildScrollView(
          
          // Memberikan padding/jarak di sekeliling konten form login sebesar 24 unit
          padding: const EdgeInsets.all(24.0),
          
          // Menyusun elemen-elemen form secara vertikal beruntun
          child: Column(
            
            // Menempatkan susunan elemen di tengah sumbu vertikal
            mainAxisAlignment: MainAxisAlignment.center,
            
            // Meregangkan ukuran komponen agar memenuhi lebar horizontal secara maksimal
            crossAxisAlignment: CrossAxisAlignment.stretch,
            
            children: [
              
              // Widget Ikon logo hotel dengan desain rounded berukuran 80 unit berwarna Indigo
              const Icon(
                Icons.hotel_rounded,
                size: 80,
                color: Colors.indigo,
              ),
              
              // Memberikan jarak vertikal pemisah sebesar 16 unit
              const SizedBox(height: 16),
              
              // Widget Teks Nama Hotel dengan gaya bold/tebal Indigo yang menonjol
              const Text(
                "Restify Hotel",
                textAlign: TextAlign.center, // Teks rata tengah
                style: TextStyle(
                  fontSize: 28,                // Ukuran font besar
                  fontWeight: FontWeight.bold, // Gaya font tebal
                  color: Colors.indigo,        // Warna indigo
                ),
              ),
              
              // Widget Teks sub-judul deskripsi aplikasi hotel
              const Text(
                "Silakan masuk untuk memesan kamar terbaik",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey, // Warna teks abu-abu lembut
                ),
              ),
              
              // Memberikan jarak vertikal pemisah sebesar 32 unit sebelum form
              const SizedBox(height: 32),

              // Widget Card pembungkus form agar memiliki aksen bayangan (elevation) yang premium dan berdimensi
              Card(
                elevation: 4, // Ketebalan bayangan kartu
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16), // Sudut kartu tumpul/bulat
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0), // Jarak dalam kartu sebesar 20 unit
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch, // Meregangkan tombol & inputan
                    children: [
                      
                      // TextField untuk menerima masukan email dari pengguna
                      TextField(
                        controller: _emailController, // Menghubungkan inputan dengan controller email
                        keyboardType: TextInputType.emailAddress, // Menyesuaikan format keyboard virtual HP dengan simbol "@"
                        decoration: InputDecoration(
                          labelText: "Email Address",          // Teks label petunjuk di atas inputan
                          prefixIcon: const Icon(Icons.email_outlined), // Ikon email di sisi kiri inputan
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12), // Mengatur border input melingkar 12 unit
                          ),
                        ),
                      ),
                      
                      // Jarak pemisah antar inputan sebesar 16 unit
                      const SizedBox(height: 16),

                      // TextField untuk menerima masukan password dari pengguna
                      TextField(
                        controller: _passwordController, // Menghubungkan inputan dengan controller password
                        obscureText: true, // Menyembunyikan karakter ketikan teks menjadi tanda bintang/bulat demi keamanan
                        decoration: InputDecoration(
                          labelText: "Password",               // Teks label petunjuk password
                          prefixIcon: const Icon(Icons.lock_outline_rounded), // Ikon gembok di sisi kiri
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12), // Mengatur border input melingkar 12 unit
                          ),
                        ),
                      ),
                      
                      // Jarak vertikal pemisah sebelum tombol login sebesar 24 unit
                      const SizedBox(height: 24),

                      // Widget Tombol Login bertipe Elevated Button dengan sentuhan warna Indigo
                      ElevatedButton(
                        // Jika _isLoading bernilai true, dinonaktifkan (null) untuk menghindari double hit request API ke server
                        onPressed: _isLoading ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo, // Warna latar belakang tombol indigo
                          foregroundColor: Colors.white,  // Warna teks/ikon tombol putih
                          padding: const EdgeInsets.symmetric(vertical: 16), // Padding atas-bawah tombol agar tebal
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12), // Sudut tombol melingkar 12 unit
                          ),
                        ),
                        // Menampilkan widget loading spinner secara interaktif jika state loading aktif, atau menampilkan teks "Login"
                        child: _isLoading
                            ? const SizedBox(
                                height: 20, // Batasan tinggi spinner
                                width: 20,  // Batasan lebar spinner
                                child: CircularProgressIndicator(
                                  color: Colors.white, // Warna spinner putih
                                  strokeWidth: 2,      // Ketebalan garis putar spinner
                                ),
                              )
                            : const Text(
                                "Login", // Teks tombol
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}