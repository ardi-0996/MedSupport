import 'package:flutter/material.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String selectedFilter = 'All Alerts';

  final List<Map<String, dynamic>> allAlerts = [
    {'room': 'Room 1.2.3', 'patient': 'El Matot', 'message': 'mau mati koyaknnya', 'type': 'High Blood Pressure', 'detectedAt': '10:10 PM • June 12, 2000', 'source': 'Vital monitor', 'status': 'Active', 'bp': '100/120 mmHg', 'temp': '36.9', 'priority': 'High Critical'},
    {'room': 'Room 1.2.3', 'patient': 'El Matot', 'message': 'High Pressure or smthng idk lol', 'type': 'High Blood Pressure', 'detectedAt': '10:10 PM • June 12, 2000', 'source': 'Vital monitor', 'status': 'Active', 'bp': '100/120 mmHg', 'temp': '36.9', 'priority': 'Medium Alerts'},
    {'room': 'Room 1.2.3', 'patient': 'El Matot', 'message': 'High Pressure or smthng idk lol', 'type': 'High Blood Pressure', 'detectedAt': '10:10 PM • June 12, 2000', 'source': 'Vital monitor', 'status': 'Resolved', 'bp': '100/120 mmHg', 'temp': '36.9', 'priority': 'Resolved'},
  ];

  List<Map<String, dynamic>> get filteredAlerts {
    if (selectedFilter == 'All Alerts') return allAlerts;
    return allAlerts.where((a) => a['priority'] == selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 Pendeteksi Dark Mode
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Alerts',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(icon: Icon(Icons.search, color: isDark ? Colors.grey[400] : Colors.grey), onPressed: () {}),
          IconButton(icon: Icon(Icons.filter_list, color: isDark ? Colors.grey[400] : Colors.grey), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[850] : Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  hintText: 'Search Alerts...',
                  hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                  prefixIcon: Icon(Icons.search, color: isDark ? Colors.grey[500] : Colors.grey[400]),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
            ),
            const SizedBox(height: 20),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All Alerts', isDark),
                  const SizedBox(width: 8),
                  _buildFilterChip('High Critical', isDark),
                  const SizedBox(width: 8),
                  _buildFilterChip('Medium Alerts', isDark),
                  const SizedBox(width: 8),
                  _buildFilterChip('Resolved', isDark),
                ],
              ),
            ),
            const SizedBox(height: 20),

            ...filteredAlerts.map((alert) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: _buildAlertDetailCard(
                    room: alert['room'],
                    patient: alert['patient'],
                    message: alert['message'],
                    type: alert['type'],
                    detectedAt: alert['detectedAt'],
                    source: alert['source'],
                    status: alert['status'],
                    bp: alert['bp'],
                    temp: alert['temp'],
                    priority: alert['priority'],
                    isDark: isDark,
                  ),
                )),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isDark) {
    bool isActive = selectedFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.blue : (isDark ? Colors.grey[850] : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isActive ? Colors.blue : (isDark ? Colors.grey[700]! : Colors.grey[300]!)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isActive ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[600]),
          ),
        ),
      ),
    );
  }

  Widget _buildAlertDetailCard({
    required String room, required String patient, required String message, required String type,
    required String detectedAt, required String source, required String status,
    required String bp, required String temp, required String priority, required bool isDark,
  }) {
    Color priorityColor;
    if (priority == 'High Critical') priorityColor = Colors.red;
    else if (priority == 'Medium Alerts') priorityColor = Colors.orange;
    else if (priority == 'Resolved') priorityColor = Colors.green;
    else priorityColor = Colors.grey;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(room, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
                    Text(patient, style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: priorityColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                child: Text(priority, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: priorityColor)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[300] : Colors.grey[700])),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.grey[50], borderRadius: BorderRadius.circular(8)),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Alert Type', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                          Text(type, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Status', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                          Text(status, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Source', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                          Text(source, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Detected', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                          Text(detectedAt, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text('BP', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                    Text(bp, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('Temp', style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey[500])),
                    Text(temp, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}