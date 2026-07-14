import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  // Status variabel untuk Switch
  bool _allNotifications = true;
  bool _chatAlerts = true;
  bool _medicationAlerts = true;
  bool _sound = true;
  bool _vibration = true;

  @override
  void initState() {
    super.initState();
    _loadSettings(); // Memuat pengaturan yang tersimpan saat layar dibuka
  }

  // Fungsi untuk mengambil data pengaturan dari memori HP
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _allNotifications = prefs.getBool('all_notifications') ?? true;
      _chatAlerts = prefs.getBool('chat_alerts') ?? true;
      _medicationAlerts = prefs.getBool('medication_alerts') ?? true;
      _sound = prefs.getBool('sound') ?? true;
      _vibration = prefs.getBool('vibration') ?? true;
    });
  }

  // Fungsi untuk menyimpan pengaturan setiap kali sakelar ditekan
  Future<void> _saveSetting(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notification Settings',
          style: TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // ================= MASTER NOTIFICATIONS =================
          _buildSectionHeader('General Settings'),
          _buildSwitchCard(
            title: 'Allow All Notifications',
            subtitle: 'Turn on/off all notification alerts from MedSupport',
            value: _allNotifications,
            onChanged: (val) {
              setState(() => _allNotifications = val);
              _saveSetting('all_notifications', val);
            },
          ),
          const SizedBox(height: 12),

          // ================= CATEGORIES SECTION =================
          _buildSectionHeader('Notification Categories'),
          _buildSwitchCard(
            title: 'Chat Alerts',
            subtitle: 'Get notified for new direct & group messages',
            // Jika All Notifications mati, paksa switch ini jadi false
            value: _allNotifications ? _chatAlerts : false,
            // Jika All Notifications mati, hilangkan fungsi onChange (jadi abu-abu)
            onChanged: _allNotifications
                ? (val) {
                    setState(() => _chatAlerts = val);
                    _saveSetting('chat_alerts', val);
                  }
                : null,
          ),
          _buildSwitchCard(
            title: 'Medication Reminders',
            subtitle: 'Alerts for upcoming and missed medications',
            value: _allNotifications ? _medicationAlerts : false,
            onChanged: _allNotifications
                ? (val) {
                    setState(() => _medicationAlerts = val);
                    _saveSetting('medication_alerts', val);
                  }
                : null,
          ),
          const SizedBox(height: 12),

          // ================= PREFERENCES SECTION =================
          _buildSectionHeader('Alert Preferences'),
          _buildSwitchCard(
            title: 'Sound',
            subtitle: 'Play sound for notifications',
            value: _allNotifications ? _sound : false,
            onChanged: _allNotifications
                ? (val) {
                    setState(() => _sound = val);
                    _saveSetting('sound', val);
                  }
                : null,
          ),
          _buildSwitchCard(
            title: 'Vibration',
            subtitle: 'Vibrate for notifications',
            value: _allNotifications ? _vibration : false,
            onChanged: _allNotifications
                ? (val) {
                    setState(() => _vibration = val);
                    _saveSetting('vibration', val);
                  }
                : null,
          ),
        ],
      ),
    );
  }

  // Widget Judul Bagian (Section)
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0, top: 8.0),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.blue[800],
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // Widget Kartu Sakelar (Switch)
  Widget _buildSwitchCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: onChanged == null ? Colors.grey[100] : Colors.white, // Jika mati (disabled), warnanya meredup
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: SwitchListTile(
        activeColor: Colors.blue,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: onChanged == null ? Colors.grey[500] : Colors.black, // Teks memudar jika disabled
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12,
            color: onChanged == null ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}