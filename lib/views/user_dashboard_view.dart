import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fe_restify/views/home_view.dart';
import 'package:fe_restify/views/history_booking_view.dart';
import 'package:fe_restify/views/akun_view.dart';

const Color _kPrimary = Color(0xFF1E3A5F);

class UserDashboardView extends StatefulWidget {
  const UserDashboardView({super.key});

  @override
  State<UserDashboardView> createState() => _UserDashboardViewState();
}

class _UserDashboardViewState extends State<UserDashboardView> {

  // Index menu aktif: 0=Katalog, 1=Pesanan Saya, 2=Akun
  int _currentIndex = 0;

  // Daftar halaman — dibuat sebagai getter (bukan final field) agar
  // setiap kali build dipanggil, widget baru dibuat dan initState jalan ulang.
  // Khusus HistoryBookingView: pakai UniqueKey() agar Flutter tahu ini widget BARU
  // dan wajib panggil initState → fetch data segar dari backend.
  Widget get _halamanAktif {
    switch (_currentIndex) {
      case 0:
        return const HomeView();
      case 1:
        // UniqueKey memaksa Flutter rebuild widget ini setiap kali tab ditap
        // sehingga initState dipanggil ulang dan data booking di-fetch ulang
        return HistoryBookingView(key: UniqueKey());
      case 2:
        return const AkunView();
      default:
        return const HomeView();
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: _kPrimary,
      statusBarIconBrightness: Brightness.light,
    ));

    return Scaffold(
      // Tampilkan halaman yang aktif — karena pakai UniqueKey pada Riwayat,
      // initState akan jalan tiap kali user tap tab Pesanan Saya
      body: _halamanAktif,

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.10),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          // Saat user tap tab, setState ganti _currentIndex
          // Flutter otomatis panggil build ulang dan _halamanAktif mengembalikan widget baru
          onTap: (int index) => setState(() => _currentIndex = index),
          selectedItemColor: _kPrimary,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.hotel_outlined),
              activeIcon: Icon(Icons.hotel),
              label: 'Katalog',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Pesanan Saya',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}
