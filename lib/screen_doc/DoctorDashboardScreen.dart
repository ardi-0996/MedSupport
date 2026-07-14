import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../screens/patient_detail_screen.dart';
import '../screens/medication_screen.dart';

import '../screens/chat_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/alerts_screen.dart';
import '../firebase/firebase_service.dart';
import '../utils/theme_notifier.dart';
import '../widgets/navigation_bar.dart';

class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Widget _buildAnimatedWidget(Widget child, int index) {
    double start = (index * 0.05).clamp(0.0, 0.8);

    final animation = Tween<Offset>(
      begin: const Offset(0, 0.2), 
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
    ));

    final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Interval(start, 1.0, curve: Curves.easeOut),
      ),
    );

    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: animation,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = darkModeNotifier.value;
    final backgroundColor = isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFC);
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final subTextColor = isDark ? Colors.grey[400] : const Color(0xFF757575);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Doctor Dashboard',
          style: TextStyle(
            color: textColor,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey[850] : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade200),
            ),
            child: IconButton(
              icon: Icon(Icons.notifications_outlined, color: isDark ? Colors.grey[300] : const Color(0xFF555555), size: 22),
              onPressed: () {},
            ),
          ),
          StreamBuilder<User?>(
            stream: FirebaseService.authStateChanges,
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data != null) {
                final user = snapshot.data!;
                return _buildProfileAvatar(user, isDark);
              } else {
                return CircleAvatar(
                  radius: 20,
                  backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
                  child: Icon(Icons.person, color: isDark ? Colors.grey[400] : Colors.white, size: 20),
                );
              }
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
          }

          final user = snapshot.data;
          // Diubah menjadi nama default untuk Dokter
          String userName = 'Dr. John Doe'; 

          if (user != null) {
            if (user.displayName != null && user.displayName!.isNotEmpty) {
              userName = 'Dr. ${user.displayName!}';
            } else if (user.email != null) {
              String email = user.email!;
              userName = email.split('@')[0];
              if (userName.isNotEmpty) {
                userName = 'Dr. ${userName[0].toUpperCase() + userName.substring(1)}';
              }
            }
          }

          List<Widget> dashboardChildren = [
            const SizedBox(height: 8),
            Text(
              _getGreeting(),
              style: TextStyle(
                fontSize: 14,
                color: const Color(0xFF1A62E8),
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              userName,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: textColor,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),

            // --- STAT CARDS ROW (Disesuaikan untuk Dokter) ---
            Row(
              children: [
                Expanded(child: _buildStatCard(value: '12', label: 'My Patients', color: const Color(0xFF1A62E8), icon: Icons.people_outline_rounded, isDark: isDark, cardColor: cardColor)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard(value: '3', label: 'Critical', color: const Color(0xFFE83A3A), icon: Icons.gpp_maybe_outlined, isDark: isDark, cardColor: cardColor)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatCard(value: '8', label: 'Consults', color: const Color(0xFF00A884), icon: Icons.assignment_ind_outlined, isDark: isDark, cardColor: cardColor)),
              ],
            ),
            const SizedBox(height: 28),

            // --- RECENT ALERTS SECTION (Dokter juga butuh ini) ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Critical Alerts',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    letterSpacing: -0.3,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AlertsScreen())
                    );
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    backgroundColor: const Color(0xFF1A62E8).withOpacity(0.08),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text(
                    'View all',
                    style: TextStyle(
                      color: Color(0xFF1A62E8),
                      fontWeight: FontWeight.bold,
                      fontSize: 13
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildAlertCard(
              room: 'ICU - Bed 3',
              patient: 'El matot',
              message: 'Patient shows irregular heart rhythm',
              priority: 'URGENT',
              priorityColor: const Color(0xFFE83A3A),
              isDark: isDark,
              cardColor: cardColor,
              textColor: textColor,
              subTextColor: subTextColor!
            ),
            const SizedBox(height: 28),

            // --- TODAY'S APPOINTMENTS / ROUNDS SECTION (Pengganti Medication) ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Today's Appointments",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    letterSpacing: -0.3,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Navigate to Appointments Schedule
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    backgroundColor: const Color(0xFF1A62E8).withOpacity(0.08),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text(
                    'View all',
                    style: TextStyle(
                      color: Color(0xFF1A62E8),
                      fontWeight: FontWeight.bold,
                      fontSize: 13
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildAppointmentCard(
              time: '09:00 AM',
              room: 'Clinic A',
              patient: 'Budi Santoso',
              type: 'CHECKUP',
              typeColor: const Color(0xFF00A884),
              isDark: isDark,
              cardColor: cardColor,
              textColor: textColor,
              subTextColor: subTextColor
            ),
            const SizedBox(height: 10),
            _buildAppointmentCard(
              time: '10:30 AM',
              room: 'ROOM 1.2.3',
              patient: 'Siti Aminah',
              type: 'WARD ROUND',
              typeColor: const Color(0xFF1A62E8),
              isDark: isDark,
              cardColor: cardColor,
              textColor: textColor,
              subTextColor: subTextColor
            ),
            const SizedBox(height: 32),
          ];

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(dashboardChildren.length, (index) {
                return _buildAnimatedWidget(dashboardChildren[index], index);
              }),
            ),
          );
        },
      ),
    );
  }

  String _getGreeting() {
    var hour = DateTime.now().hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 17) return 'GOOD AFTERNOON';
    if (hour < 21) return 'GOOD EVENING';
    return 'GOOD NIGHT';
  }

  Widget _buildProfileAvatar(User user, bool isDark) {
    String userName = user.displayName ?? user.email?.split('@')[0] ?? 'D';
    String photoUrl = user.photoURL ?? '';

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF1A62E8).withOpacity(0.3), width: 2),
      ),
      child: CircleAvatar(
        radius: 18,
        backgroundColor: const Color(0xFF1A62E8),
        backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
        onBackgroundImageError: photoUrl.isNotEmpty ? (_, __) {} : null,
        child: photoUrl.isEmpty
            ? Text(
                userName.isNotEmpty ? userName[0].toUpperCase() : 'D',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
              )
            : null,
      ),
    );
  }

  Widget _buildStatCard({
    required String value, 
    required String label, 
    required Color color, 
    required IconData icon, 
    required bool isDark,
    required Color cardColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[850]! : Colors.grey.shade100, width: 1),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            value, 
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color, height: 1),
          ),
          const SizedBox(height: 4),
          Text(
            label, 
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[400] : const Color(0xFF666666)),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard({
    required String room, 
    required String patient, 
    required String message, 
    required String priority, 
    required Color priorityColor, 
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[850]! : Colors.grey.shade100, width: 1),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 4, 
            height: 44, 
            decoration: BoxDecoration(color: priorityColor, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$room • $patient', 
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor),
                ),
                const SizedBox(height: 4),
                Text(
                  message, 
                  style: TextStyle(fontSize: 13, color: subTextColor, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: priorityColor.withOpacity(0.08), 
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              priority, 
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: priorityColor, letterSpacing: 0.3),
            ),
          ),
        ],
      ),
    );
  }

  // Card baru untuk Dokter (Menggantikan Medication Card)
  Widget _buildAppointmentCard({
    required String time, 
    required String room, 
    required String patient, 
    required String type, 
    required Color typeColor, 
    required bool isDark,
    required Color cardColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[850]! : Colors.grey.shade100, width: 1),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 4, 
            height: 40, 
            decoration: BoxDecoration(color: const Color(0xFF1A62E8), borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$time - $patient', 
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textColor),
                ),
                const SizedBox(height: 4),
                Text(
                  room, 
                  style: TextStyle(fontSize: 12, color: subTextColor, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: typeColor.withOpacity(0.08), 
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              type, 
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: typeColor, letterSpacing: 0.3),
            ),
          ),
        ],
      ),
    );
  }
}