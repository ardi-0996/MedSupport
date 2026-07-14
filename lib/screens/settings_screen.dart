import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medical_support/firebase/firebase_service.dart';
import 'package:medical_support/utils/theme_notifier.dart';
import 'profile_information_screen.dart'; 
import 'change_password_screen.dart';
import 'notification_settings_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final User? currentUser = FirebaseService.getCurrentUser();
  
  bool _isBiometricEnabled = false;
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadSettingsData();
  }

  Future<void> _loadSettingsData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isBiometricEnabled = prefs.getBool('isBiometricEnabled') ?? false;
      _isDarkMode = prefs.getBool('isDarkMode') ?? false;
      darkModeNotifier.value = _isDarkMode;
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isBiometricEnabled = value;
    });
    await prefs.setBool('isBiometricEnabled', value);
  }

  Future<void> _toggleDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
    
    setState(() {
      _isDarkMode = value;
    });
    
    darkModeNotifier.value = value;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = darkModeNotifier.value;
    final backgroundColor = isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFC);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    List<Widget> settingsChildren = [
      // --- HEADER TITLE ---
      Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: Text(
          'Settings',
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -0.5),
        ),
      ),

      // --- KARTU PROFIL ---
      currentUser == null
          ? Center(child: Text('No user logged in', style: TextStyle(color: textColor)))
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
                }

                String name = 'Unknown Staff';
                String email = currentUser!.email ?? 'No Email';
                String staffId = 'SLA-1002';
                String phone = '+62 881-123-4567-8901';

                if (snapshot.hasData && snapshot.data!.exists) {
                  var data = snapshot.data!.data() as Map<String, dynamic>;
                  name = data.containsKey('name') ? data['name'] : name;
                  email = data.containsKey('email') ? data['email'] : email;
                  staffId = data.containsKey('staffId') ? data['staffId'] : staffId;
                  phone = data.containsKey('phone') ? data['phone'] : phone;
                }

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Avatar Squircle Modern
                      Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.blue.withOpacity(0.15) : const Color(0xFFE2EAFC),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Center(
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : '?',
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1A62E8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.grey[800] : Colors.grey[100],
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('ID: $staffId', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[400] : Colors.grey[700])),
                            ),
                            const SizedBox(height: 4),
                            Text(email, style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.grey[100], shape: BoxShape.circle),
                        child: Icon(Icons.edit_rounded, color: isDark ? Colors.white : Colors.grey[700], size: 20),
                      ),
                    ],
                  ),
                );
              },
            ),
      const SizedBox(height: 32),

      // --- SECTION: ACCOUNT ---
      _buildSectionGroup(
        title: 'Account',
        isDark: isDark,
        children: [
          _buildSettingsItem(
            icon: Icons.person_outline_rounded, iconColor: const Color(0xFF1A62E8),
            title: 'Profile Information', subtitle: 'View and update your data', isDark: isDark,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileInformationScreen())),
          ),
          _buildDivider(isDark),
          _buildSettingsItem(
            icon: Icons.lock_outline_rounded, iconColor: const Color(0xFFF09A00),
            title: 'Change Password', subtitle: 'Update your account password', isDark: isDark,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ChangePasswordScreen())),
          ),
          _buildDivider(isDark),
          _buildSwitchItem(
            icon: Icons.fingerprint_rounded, iconColor: const Color(0xFF00A884),
            title: 'Biometric Login', subtitle: 'Use fingerprint or face ID', value: _isBiometricEnabled, isDark: isDark, onChanged: _toggleBiometric,
          ),
          _buildDivider(isDark),
          _buildSettingsItem(
            icon: Icons.security_outlined, iconColor: const Color(0xFFE83A3A),
            title: 'Privacy & Security', subtitle: 'Manage privacy preferences', isDark: isDark, onTap: () {},
          ),
        ],
      ),
      const SizedBox(height: 24),

      // --- SECTION: PREFERENCES ---
      _buildSectionGroup(
        title: 'Preferences',
        isDark: isDark,
        children: [
          _buildSettingsItem(
            icon: Icons.notifications_outlined, iconColor: const Color(0xFF8C54FF),
            title: 'Notifications', subtitle: 'Manage alert preferences', isDark: isDark,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationSettingsScreen())),
          ),
          _buildDivider(isDark),
          _buildSwitchItem(
            icon: Icons.brightness_6_outlined, iconColor: const Color(0xFF1A62E8),
            title: 'Dark Mode', subtitle: 'Enable dark theme appearance', value: _isDarkMode, isDark: isDark, onChanged: _toggleDarkMode,
          ),
          _buildDivider(isDark),
          _buildSettingsItem(
            icon: Icons.language_outlined, iconColor: const Color(0xFF00A884),
            title: 'Language', subtitle: 'Choose preferred language', isDark: isDark, onTap: () {},
          ),
        ],
      ),
      const SizedBox(height: 24),

      // --- SECTION: ABOUT ---
      _buildSectionGroup(
        title: 'About',
        isDark: isDark,
        children: [
          _buildSettingsItem(
            icon: Icons.info_outline_rounded, iconColor: const Color(0xFF1A62E8),
            title: 'About MedSupport', subtitle: 'App version 2.1.0', isDark: isDark, onTap: () {},
          ),
          _buildDivider(isDark),
          _buildSettingsItem(
            icon: Icons.help_outline_rounded, iconColor: const Color(0xFFF09A00),
            title: 'Help & Support', subtitle: 'Contact our support team', isDark: isDark, onTap: () {},
          ),
        ],
      ),
      const SizedBox(height: 32),

      // --- LOGOUT BUTTON ---
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => _showLogoutDialog(context, isDark),
          icon: const Icon(Icons.logout_rounded, color: Colors.white, size: 22),
          label: const Text('LOG OUT', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE83A3A),
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            elevation: 0, // Dibuat flat agar lebih modern
          ),
        ),
      ),
      const SizedBox(height: 32),
    ];

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(settingsChildren.length, (index) {
              return _AnimatedListItem(
                index: index,
                child: settingsChildren[index],
              );
            }),
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPER: GROUP KARTU ---
  Widget _buildSectionGroup({required String title, required bool isDark, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.grey[400] : Colors.grey[600], letterSpacing: 0.5, textBaseline: TextBaseline.alphabetic)),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  // --- WIDGET HELPER: ITEM PENGATURAN ---
  Widget _buildSettingsItem({required IconData icon, required Color iconColor, required String title, required String subtitle, required bool isDark, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: iconColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1A1A1A))),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: isDark ? Colors.grey[600] : Colors.grey[400], size: 24),
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPER: SWITCH PENGATURAN ---
  Widget _buildSwitchItem({required IconData icon, required Color iconColor, required String title, required String subtitle, required bool value, required bool isDark, required ValueChanged<bool> onChanged}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: iconColor.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1A1A1A))),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey[400] : Colors.grey[500])),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF1A62E8),
            activeTrackColor: const Color(0xFF1A62E8).withOpacity(0.3),
            inactiveThumbColor: isDark ? Colors.grey[400] : Colors.grey[300],
            inactiveTrackColor: isDark ? Colors.grey[800] : Colors.grey[200],
          ),
        ],
      ),
    );
  }

  // --- WIDGET HELPER: PEMISAH INTERNAL KARTU ---
  Widget _buildDivider(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 64.0, right: 16.0), // Menjorok sejajar dengan teks
      child: Divider(height: 1, thickness: 1, color: isDark ? Colors.grey[850] : Colors.grey[100]),
    );
  }

  // --- DIALOG LOGOUT ELEGAN ---
  void _showLogoutDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          elevation: 8,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFFE83A3A).withOpacity(0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.logout_rounded, color: Color(0xFFE83A3A), size: 32),
                ),
                const SizedBox(height: 20),
                Text('Log Out', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A))),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to log out from your account? You will need to enter your credentials again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[400] : Colors.grey[600], height: 1.4),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('Cancel', style: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey[700], fontWeight: FontWeight.w600, fontSize: 16)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await FirebaseService.logout();
                          if (context.mounted) {
                            Navigator.pop(context);
                            Navigator.pushReplacementNamed(context, '/login');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE83A3A),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: const Text('Log Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Widget Animasi Staggered List
class _AnimatedListItem extends StatefulWidget {
  final Widget child;
  final int index;
  const _AnimatedListItem({required this.child, required this.index});
  @override
  State<_AnimatedListItem> createState() => _AnimatedListItemState();
}
class _AnimatedListItemState extends State<_AnimatedListItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    Future.delayed(Duration(milliseconds: 40 * widget.index), () { if (mounted) _controller.forward(); });
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) { return FadeTransition(opacity: _fadeAnimation, child: SlideTransition(position: _slideAnimation, child: widget.child)); }
}