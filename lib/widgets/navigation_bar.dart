import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/dashboard_screen.dart';
import '../screens/patients_screen.dart';
import '../screens/medication_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/settings_screen.dart';
import '../firebase/firebase_service.dart';

class CustomBottomNavBar extends StatefulWidget {
  final int currentIndex;
  const CustomBottomNavBar({super.key, this.currentIndex = 0});

  @override
  State<CustomBottomNavBar> createState() => _CustomBottomNavBarState();
}

class _CustomBottomNavBarState extends State<CustomBottomNavBar> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.currentIndex;
  }

  final List<Widget> _pages = [
    const DashboardScreen(),
    const PatientsScreen(),
    const MedicationScreen(),
    const ChatScreen(),
    const SettingsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // 🔥 FUNGSI LOGOUT YANG MEMBERSIHKAN SEMUA SESSION
  Future<void> _logout() async {
    // Tampilkan konfirmasi logout
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Tampilkan loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // 1. Hapus session dari SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('isLoggedIn');
      await prefs.remove('userId');
      await prefs.remove('userEmail');
      await prefs.remove('userName');
      await prefs.remove('userPhoto');
      await prefs.remove('isBiometricEnabled'); // Opsional: reset biometrik

      // 2. Logout dari Firebase
      await FirebaseService.logout();

      // 3. Tutup loading
      if (mounted) Navigator.pop(context);

      // 4. Navigasi ke Login Screen
      if (mounted) {
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      // Tutup loading jika error
      if (mounted) Navigator.pop(context);
      
      // Tampilkan error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal logout: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color navBarColor = Colors.blue[600] ?? Colors.blue;

    return Scaffold(
      body: _pages[_selectedIndex],
      
      bottomNavigationBar: Container(
        color: navBarColor,
        child: SafeArea(
          child: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _selectedIndex,
            onTap: _onItemTapped,
            elevation: 0,
            
            backgroundColor: navBarColor,
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white.withOpacity(0.6),
            selectedFontSize: 12,
            unselectedFontSize: 12,
            
            items: [
              const BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(Icons.dashboard_rounded),
                ),
                label: 'Dashboard',
              ),
              const BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(Icons.people_alt_outlined),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(Icons.people_alt),
                ),
                label: 'Patients',
              ),
              const BottomNavigationBarItem(
                icon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(Icons.medical_information_outlined),
                ),
                activeIcon: Padding(
                  padding: EdgeInsets.only(bottom: 4.0),
                  child: Icon(Icons.medical_information),
                ),
                label: 'Medication',
              ),
              
              BottomNavigationBarItem(
                label: 'Chat',
                icon: Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collectionGroup('messages')
                        .where('receiverId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                        .where('isRead', isEqualTo: false) 
                        .snapshots(),
                    builder: (context, snapshot) {
                      int unreadCount = 0;
                      if (snapshot.hasData) {
                        unreadCount = snapshot.data!.docs.length;
                      }
                      return Badge(
                        isLabelVisible: unreadCount > 0,
                        backgroundColor: Colors.white,
                        label: Text(
                          unreadCount.toString(),
                          style: TextStyle(
                            color: navBarColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        child: Icon(
                          _selectedIndex == 3 
                              ? Icons.chat_bubble_rounded 
                              : Icons.chat_bubble_outline_rounded,
                        ),
                      );
                    },
                  ),
                ),
              ),
              
              // 🔥 MENU SETTINGS DITAMBAHKAN LOGOUT DI DALAMNYA
              BottomNavigationBarItem(
                label: 'Settings',
                icon: Padding(
                  padding: const EdgeInsets.only(bottom: 4.0),
                  child: Icon(
                    _selectedIndex == 4 
                        ? Icons.settings 
                        : Icons.settings_outlined,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      
      // 🔥 TAMBAHKAN FLOATING ACTION BUTTON UNTUK LOGOUT CEPAT (OPSIONAL)
      // Jika ingin logout cepat dari mana saja, uncomment kode di bawah
      // floatingActionButton: FloatingActionButton.small(
      //   onPressed: _logout,
      //   backgroundColor: Colors.red,
      //   child: const Icon(Icons.logout, color: Colors.white),
      // ),
      // floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}