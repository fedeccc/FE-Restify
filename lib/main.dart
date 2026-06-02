// Import package material bawaan Flutter untuk mengakses komponen-komponen UI berbasis Material Design
import 'package:flutter/material.dart';

// Import halaman LoginView agar kita bisa menjadikannya sebagai halaman utama ketika aplikasi dijalankan
import 'package:fe_restify/views/login_view.dart';

/// Fungsi [main] merupakan pintu masuk utama (entry point) dari seluruh siklus hidup aplikasi Flutter.
/// Ketika aplikasi hotel ini dimulai, sistem Flutter akan mengeksekusi baris kode di dalam fungsi ini pertama kali.
void main() {
  
  // Memulai dan menjalankan widget akar (root widget) dari aplikasi kita, yaitu MyApp
  runApp(const MyApp());
}

/// Kelas [MyApp] berfungsi sebagai kerangka dasar utama aplikasi yang mengatur konfigurasi global.
/// 
/// Menggunakan [StatelessWidget] karena properti konfigurasi aplikasi (seperti tema dan nama aplikasi) 
/// bersifat statis dan tidak memerlukan perubahan state/data secara dinamis pada level root ini.
class MyApp extends StatelessWidget {
  
  /// Constructor konstan [MyApp] yang berguna untuk mengoptimalkan kinerja render widget oleh mesin Flutter.
  const MyApp({super.key});

  /// Fungsi [build] bertugas merancang dan menyusun tampilan widget yang dikembalikan oleh [MyApp].
  @override
  Widget build(BuildContext context) {
    
    // Mengembalikan widget MaterialApp yang menyediakan fondasi dasar aplikasi Android/iOS seperti navigasi dan gaya visual
    return MaterialApp(
      
      // Menentukan judul/nama aplikasi yang akan terdaftar pada sistem operasi
      title: 'Hotel Booking Restify',
      
      // Menyembunyikan banner merah bertuliskan "DEBUG" di sudut kanan atas layar agar UI terlihat premium dan profesional saat bahan sidang
      debugShowCheckedModeBanner: false,
      
      // Menentukan konfigurasi tema warna dan gaya desain visual global untuk seluruh halaman aplikasi
      theme: ThemeData(
        
        // Membuat skema warna harmonis berbasis Material 3 dengan warna benih (seed color) biru tua / indigo
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        
        // Mengaktifkan panduan desain Material 3 terbaru dari Google untuk widget yang modern dan responsif
        useMaterial3: true,
      ),
      
      // Menetapkan halaman pertama yang wajib muncul secara otomatis di layar HP user saat aplikasi dibuka, yaitu [LoginView]
      home: const LoginView(),
    );
  }
}