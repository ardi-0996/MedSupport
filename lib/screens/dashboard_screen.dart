import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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

class _DashboardScreenState extends State<DashboardScreen> with SingleTickerProviderStateMixin {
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
          'Dashboard',
          style: TextStyle(color: textColor, fontSize: 22, fontWeight: FontWeight.bold, letterSpacing: -0.5),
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
                return _buildProfileAvatar(snapshot.data!, isDark);
              }
              return CircleAvatar(
                radius: 20,
                backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
                child: Icon(Icons.person, color: isDark ? Colors.grey[400] : Colors.white, size: 20),
              );
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: StreamBuilder<User?>(
        stream: FirebaseService.authStateChanges,
        builder: (context, authSnapshot) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
          }

          final user = authSnapshot.data;
          String userName = 'Nurse Staff';
          if (user != null) {
            if (user.displayName != null && user.displayName!.isNotEmpty) {
              userName = user.displayName!;
            } else if (user.email != null) {
              userName = user.email!.split('@')[0];
              if (userName.isNotEmpty) userName = userName[0].toUpperCase() + userName.substring(1);
            }
          }

          // Sinkronisasi Data Pasien Real-time
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseService.getPatientsStream(),
            builder: (context, patientSnapshot) {
              int totalPatients = 0;
              int criticalPatients = 0;
              List<QueryDocumentSnapshot> alertPatients = [];

              if (patientSnapshot.hasData) {
                totalPatients = patientSnapshot.data!.docs.length;
                alertPatients = patientSnapshot.data!.docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return (data['status'] ?? '').toString().toLowerCase() == 'critical';
                }).toList();
                criticalPatients = alertPatients.length;
              }

              // Sinkronisasi Data Medikasi Real-time
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseService.getMedicationsStream(),
                builder: (context, medSnapshot) {
                  int pendingMedications = 0;
                  List<QueryDocumentSnapshot> activeMeds = [];

                  if (medSnapshot.hasData) {
                    activeMeds = medSnapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      return data['status'] != 'Completed';
                    }).toList();
                    pendingMedications = activeMeds.length;
                  }

                  List<Widget> dashboardChildren = [
                    const SizedBox(height: 8),
                    Text(
                      _getGreeting(),
                      style: const TextStyle(fontSize: 14, color: Color(0xFF1A62E8), fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      userName,
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -0.5),
                    ),
                    const SizedBox(height: 24),

                    // --- STAT CARDS ---
                    Row(
                      children: [
                        Expanded(child: _buildStatCard(value: totalPatients.toString(), label: 'Patients', color: const Color(0xFF1A62E8), icon: Icons.people_outline_rounded, isDark: isDark, cardColor: cardColor)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildStatCard(value: criticalPatients.toString(), label: 'Critical', color: const Color(0xFFE83A3A), icon: Icons.gpp_maybe_outlined, isDark: isDark, cardColor: cardColor)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildStatCard(value: pendingMedications.toString(), label: 'Medications', color: const Color(0xFF00A884), icon: Icons.medication_outlined, isDark: isDark, cardColor: cardColor)),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // --- RECENT ALERTS ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Recent Alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -0.3)),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AlertsScreen())),
                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), backgroundColor: const Color(0xFF1A62E8).withOpacity(0.08), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                          child: const Text('View all', style: TextStyle(color: Color(0xFF1A62E8), fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    
                    if (alertPatients.isEmpty)
                      Center(child: Padding(padding: const EdgeInsets.all(16.0), child: Text('No active critical alerts', style: TextStyle(color: subTextColor))))
                    else
                      ...alertPatients.take(2).map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10.0),
                          child: _buildAlertCard(
                            room: 'RM ${data['room'] ?? '-'}',
                            patient: data['name'] ?? 'Unknown',
                            message: data['diagnosis'] ?? 'Critical Status Alert',
                            priority: 'HIGH',
                            priorityColor: const Color(0xFFE83A3A),
                            isDark: isDark, cardColor: cardColor, textColor: textColor, subTextColor: subTextColor!,
                          ),
                        );
                      }),

                    const SizedBox(height: 28),

                    // --- TODAY'S MEDICATION DUE ---
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Today's Medication Due", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -0.3)),
                        TextButton(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CustomBottomNavBar(currentIndex: 2))),
                          style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), backgroundColor: const Color(0xFF1A62E8).withOpacity(0.08), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                          child: const Text('View all', style: TextStyle(color: Color(0xFF1A62E8), fontWeight: FontWeight.bold, fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    
                    if (activeMeds.isEmpty)
                      Center(child: Padding(padding: const EdgeInsets.all(16.0), child: Text('No pending medications', style: TextStyle(color: subTextColor))))
                    else
                      ...activeMeds.take(3).map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        Color statusColor = data['status'] == 'Overdue' ? const Color(0xFFE83A3A) : const Color(0xFFFF9F43);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10.0),
                          child: _buildMedicationCard(
                            name: data['medication'] ?? 'Unknown Med',
                            room: data['room'] ?? '-',
                            patient: data['name'] ?? 'Patient',
                            status: data['status'] ?? 'PENDING',
                            statusColor: statusColor,
                            isDark: isDark, cardColor: cardColor, textColor: textColor, subTextColor: subTextColor!,
                          ),
                        );
                      }),
                      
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
              );
            },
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
    String userName = user.displayName ?? user.email?.split('@')[0] ?? 'U';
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
                userName.isNotEmpty ? userName[0].toUpperCase() : 'U',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
              )
            : null,
      ),
    );
  }

  Widget _buildStatCard({
    required String value, required String label, required Color color, 
    required IconData icon, required bool isDark, required Color cardColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[850]! : Colors.grey.shade100, width: 1),
        boxShadow: [
          if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color, height: 1)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[400] : const Color(0xFF666666))),
        ],
      ),
    );
  }

  Widget _buildAlertCard({
    required String room, required String patient, required String message, 
    required String priority, required Color priorityColor, required bool isDark,
    required Color cardColor, required Color textColor, required Color subTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[850]! : Colors.grey.shade100, width: 1),
        boxShadow: [
          if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 12, offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(width: 4, height: 44, decoration: BoxDecoration(color: priorityColor, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$room • $patient', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(message, style: TextStyle(fontSize: 13, color: subTextColor, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: priorityColor.withOpacity(0.08), borderRadius: BorderRadius.circular(30)),
            child: Text(priority, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: priorityColor, letterSpacing: 0.3)),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationCard({
    required String name, required String room, required String patient, 
    required String status, required Color statusColor, required bool isDark,
    required Color cardColor, required Color textColor, required Color subTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[850]! : Colors.grey.shade100, width: 1),
        boxShadow: [
          if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 12, offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Container(width: 4, height: 40, decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('$room • $patient', style: TextStyle(fontSize: 12, color: subTextColor, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(color: statusColor.withOpacity(0.08), borderRadius: BorderRadius.circular(30)),
            child: Text(status.toUpperCase(), style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor, letterSpacing: 0.3)),
          ),
        ],
      ),
    );
  }
}