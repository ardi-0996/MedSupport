import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'patients_screen.dart';
import 'medication_screen.dart';
import 'chat_screen.dart';
import 'settings_screen.dart';
import 'alerts_screen.dart';
import '../firebase/firebase_service.dart';
import '../utils/theme_notifier.dart';
import '../widgets/navigation_bar.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final isDark = darkModeNotifier.value;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Dashboard',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.notifications_outlined, color: isDark ? Colors.grey[400] : Colors.grey),
            onPressed: () {},
          ),
          StreamBuilder<User?>(
            stream: FirebaseService.authStateChanges,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data != null) {
                final user = snapshot.data!;
                return _buildProfileAvatar(user);
              } else {
                return CircleAvatar(
                  radius: 18,
                  backgroundColor: isDark ? Colors.grey[700] : Colors.grey,
                  child: const Icon(Icons.person, color: Colors.white, size: 18),
                );
              }
            },
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data;
          String userName = 'Nurse Tardish';

          if (user != null) {
            if (user.displayName != null && user.displayName!.isNotEmpty) {
              userName = user.displayName!;
            } else if (user.email != null) {
              String email = user.email!;
              userName = email.split('@')[0];
              if (userName.isNotEmpty) {
                userName = userName[0].toUpperCase() + userName.substring(1);
              }
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.blue[300] : Colors.blue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  userName,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(child: _buildStatCard(value: '44', label: 'Patients', color: Colors.blue, icon: Icons.people_outline, isDark: isDark)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildStatCard(value: '44', label: 'Critical', color: Colors.red, icon: Icons.priority_high, isDark: isDark)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildStatCard(value: '44', label: 'Medical', color: Colors.green, icon: Icons.medication_outlined, isDark: isDark)),
                  ],
                ),
                const SizedBox(height: 24),

                // 🔥 RECENT ALERTS SECTION
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recent Alerts',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        // 🔥 PERBAIKAN: Navigasi ke AlertsScreen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AlertsScreen()
                          )
                        );
                      },
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: Text(
                        'View all',
                        style: TextStyle(
                          color: isDark ? Colors.blue[300] : Colors.blue,
                          fontWeight: FontWeight.w500,
                          fontSize: 14
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildAlertCard(
                  room: 'ROOM 1.2.3',
                  patient: 'El matot',
                  message: 'High Pressure or smthng idk lol',
                  priority: 'HIGH',
                  priorityColor: Colors.red[700]!,
                  isDark: isDark
                ),
                const SizedBox(height: 8),
                _buildAlertCard(
                  room: 'ROOM 1.2.3',
                  patient: 'El matot',
                  message: 'High Pressure, or smthng idk lol',
                  priority: 'MEDIUM',
                  priorityColor: Colors.orange[700]!,
                  isDark: isDark
                ),
                const SizedBox(height: 24),

                // 🔥 TODAY'S MEDICATION DUE SECTION
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Today's Medication Due",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        // 🔥 Navigasi ke MedicationScreen DENGAN NAVBAR
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CustomBottomNavBar(
                              currentIndex: 2, // Index 2 = Medication
                            )
                          )
                        );
                      },
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      child: Text(
                        'View all',
                        style: TextStyle(
                          color: isDark ? Colors.blue[300] : Colors.blue,
                          fontWeight: FontWeight.w500,
                          fontSize: 14
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildMedicationCard(
                  name: 'Paracetamol 500mg',
                  room: 'ROOM 1.2.3',
                  patient: 'El matot',
                  status: 'GIVEN',
                  statusColor: Colors.green[700]!,
                  isDark: isDark
                ),
                const SizedBox(height: 8),
                _buildMedicationCard(
                  name: 'Cyanide 500mg',
                  room: 'ROOM 1.2.3',
                  patient: 'El matot',
                  status: 'PENDING',
                  statusColor: Colors.orange[700]!,
                  isDark: isDark
                ),
                const SizedBox(height: 8),
                _buildMedicationCard(
                  name: 'Uranium 500mg',
                  room: 'ROOM 1.2.3',
                  patient: 'El matot',
                  status: 'PENDING',
                  statusColor: Colors.orange[700]!,
                  isDark: isDark
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    if (hour < 21) return 'Good Evening,';
    return 'Good Night,';
  }

  Widget _buildProfileAvatar(User user) {
    String userName = user.displayName ?? user.email?.split('@')[0] ?? 'U';
    String photoUrl = user.photoURL ?? '';

    if (photoUrl.isNotEmpty) {
      return CircleAvatar(
        radius: 18,
        backgroundImage: NetworkImage(photoUrl),
        onBackgroundImageError: (_, __) {},
        child: photoUrl.isEmpty
            ? Text(userName.isNotEmpty ? userName[0].toUpperCase() : 'U', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white))
            : null,
      );
    } else {
      return CircleAvatar(
        radius: 18,
        backgroundColor: Colors.blue,
        child: Text(userName.isNotEmpty ? userName[0].toUpperCase() : 'U', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
      );
    }
  }

  Widget _buildStatCard({required String value, required String label, required Color color, required IconData icon, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[600])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard({required String room, required String patient, required String message, required String priority, required Color priorityColor, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(width: 4, height: 50, decoration: BoxDecoration(color: priorityColor, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$room · $patient', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 2),
                Text(message, style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[700])),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(color: priorityColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
            child: Text(priority, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: priorityColor)),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationCard({required String name, required String room, required String patient, required String status, required Color statusColor, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(width: 4, height: 40, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 2),
                Text('$room · $patient', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
            child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
          ),
        ],
      ),
    );
  }
}