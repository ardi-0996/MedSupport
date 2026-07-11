import 'package:flutter/material.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  // Status default sakelar (Switch)
  bool _allNotifications = true;
  bool _messageAlerts = true;
  bool _sound = true;
  bool _vibration = true;
  bool _updateAlerts = false;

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
          _buildSectionHeader('General Settings'),
          _buildSwitchCard(
            title: 'Allow All Notifications',
            subtitle: 'Turn on/off all notification alerts from MedSupport',
            value: _allNotifications,
            onChanged: (val) {
              setState(() {
                _allNotifications = val;
              });
            },
          ),
          const SizedBox(height: 16),
          
          _buildSectionHeader('Alert Types'),
          _buildSwitchCard(
            title: 'New Message Alerts',
            subtitle: 'Get notified when a staff or nurse sends you a message',
            value: _allNotifications && _messageAlerts,
            onChanged: _allNotifications
                ? (val) => setState(() => _messageAlerts = val)
                : null, // Otomatis terkunci jika "Allow All Notifications" mati
          ),
          _buildSwitchCard(
            title: 'System & Security Updates',
            subtitle: 'Important notifications about app maintenance or account safety',
            value: _allNotifications && _updateAlerts,
            onChanged: _allNotifications
                ? (val) => setState(() => _updateAlerts = val)
                : null,
          ),
          const SizedBox(height: 16),

          _buildSectionHeader('Alert Style'),
          _buildSwitchCard(
            title: 'Sound',
            subtitle: 'Play sound for incoming notifications',
            value: _allNotifications && _sound,
            onChanged: _allNotifications
                ? (val) => setState(() => _sound = val)
                : null,
          ),
          _buildSwitchCard(
            title: 'Vibrate',
            subtitle: 'Vibrate on incoming alerts',
            value: _allNotifications && _vibration,
            onChanged: _allNotifications
                ? (val) => setState(() => _vibration = val)
                : null,
          ),
        ],
      ),
    );
  }

  // Widget untuk Judul Bagian (Section)
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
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
        color: Colors.white,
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
            color: onChanged == null ? Colors.grey[400] : Colors.black,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(
            fontSize: 12, 
            color: onChanged == null ? Colors.grey[300] : Colors.grey[500],
          ),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}