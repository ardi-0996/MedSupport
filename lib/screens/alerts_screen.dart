import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../firebase/firebase_service.dart';
import '../firebase/notification_service.dart'; // Pastikan path ini sesuai dengan file Anda

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String selectedFilter = 'All Alerts';
  final TextEditingController _searchController = TextEditingController();
  
  // 🔥 TAMBAHAN: Variabel untuk mendengarkan perubahan data secara spesifik
  StreamSubscription<QuerySnapshot>? _alertSubscription;
  // Menyimpan ID pasien yang sudah diberi notifikasi agar tidak berulang/spam
  final Set<String> _notifiedPatientIds = {}; 

  @override
  void initState() {
    super.initState();
    _listenForNewAlerts(); // Jalankan listener notifikasi saat halaman dibuka
  }

  // =====================================================================
  // 🔥 FUNGSI LISTENER NOTIFIKASI REAL-TIME (DENGAN CEK PENGATURAN)
  // =====================================================================
  void _listenForNewAlerts() {
    _alertSubscription = FirebaseService.getPatientsStream().listen((snapshot) async {
      // 1. Cek pengaturan dari SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      bool isAllNotifOn = prefs.getBool('all_notifications') ?? true;
      
      // Jika master notifikasi dimatikan, hentikan proses (jangan kirim notif)
      if (!isAllNotifOn) return; 

      // 2. Cek setiap perubahan dokumen (ada data baru atau data diupdate)
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
          final data = change.doc.data() as Map<String, dynamic>;
          final status = (data['status'] ?? '').toString().toLowerCase();
          final patientId = change.doc.id;

          // 3. Jika statusnya bahaya (Critical / Pending)
          if (status == 'critical' || status == 'pending') {
            // Cek apakah pasien ini SUDAH dinotifikasi sebelumnya di sesi ini?
            // Jika belum, kirim notifikasi!
            if (!_notifiedPatientIds.contains(patientId)) {
              _notifiedPatientIds.add(patientId);

              String alertTitle = status == 'critical' ? '🚨 CRITICAL ALERT!' : '⚠️ Medical Alert';
              String alertBody = '${data['name']} (Room ${data['room']}) requires immediate attention!';

              // 4. Panggil service notifikasi Anda
              // Jika Anda menggunakan push notif/local notif, ganti parametern হোমিওপ্যাথির sesuai fungsi Anda.
              // Asumsi menggunakan fungsi yang sama seperti di Chat Screen:
              try {
                // Catatan: Jika ini notifikasi global untuk admin, mungkin Anda memakai Local Notification
                // Sesuaikan fungsi di bawah ini dengan fungsi yang ada di NotificationService Anda.
                await NotificationService.sendPushNotification(
                  'ADMIN_TOPIC', // Atau ID user admin/perawat
                  alertTitle, 
                  alertBody
                );
              } catch (e) {
                debugPrint('Gagal mengirim notif alert: $e');
              }
            }
          } else {
            // Jika status pasien kembali normal (active/discharged), 
            // hapus dari memori agar nanti kalau dia kritis lagi, notifnya bisa bunyi lagi.
            _notifiedPatientIds.remove(patientId);
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _alertSubscription?.cancel(); // 🔥 Jangan lupa matikan listener saat halaman ditutup
    super.dispose();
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
          IconButton(icon: Icon(Icons.filter_list, color: isDark ? Colors.grey[400] : Colors.grey), onPressed: () {}),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- BAGIAN SEARCH & FILTER ---
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kolom Search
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
                    controller: _searchController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                      hintText: 'Search Alerts by Patient or Room...',
                      hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                      prefixIcon: Icon(Icons.search, color: isDark ? Colors.grey[500] : Colors.grey[400]),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(14),
                    ),
                    // Trigger rebuild saat diketik untuk pencarian real-time
                    onChanged: (value) => setState(() {}),
                  ),
                ),
                const SizedBox(height: 20),

                // Filter Chips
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
              ],
            ),
          ),
          
          // --- BAGIAN LIST ALERTS (REAL-TIME FIRESTORE) ---
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseService.getPatientsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.blue));
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error: ${snapshot.error}', style: TextStyle(color: isDark ? Colors.white : Colors.black)),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text('No active alerts.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600])),
                  );
                }

                // 1. Mapping data Pasien dari Firebase menjadi format Alert
                List<Map<String, dynamic>> dynamicAlerts = snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final status = (data['status'] ?? '').toString().toLowerCase();

                  // Konversi status pasien menjadi tingkat prioritas Alert
                  String priority = 'Resolved'; // Default jika active/discharged
                  if (status == 'critical') {
                    priority = 'High Critical';
                  } else if (status == 'pending') {
                    priority = 'Medium Alerts';
                  }

                  return {
                    'id': doc.id,
                    'room': data['room'] != null ? 'Room ${data['room']}' : 'Room -',
                    'patient': data['name'] ?? 'Unknown Patient',
                    'message': data['diagnosis'] ?? 'Status Alert Notification',
                    'type': data['diagnosis'] ?? 'General Alert',
                    'detectedAt': 'Recent Update', 
                    'source': 'Vital monitor',
                    'status': status.toUpperCase(),
                    'bp': data['bloodPressure'] ?? '-',
                    'temp': data['temperature'] != null ? '${data['temperature']}°C' : '-',
                    'priority': priority,
                  };
                }).toList();

                // 2. Terapkan logika Filter Kategori
                if (selectedFilter != 'All Alerts') {
                  dynamicAlerts = dynamicAlerts.where((a) => a['priority'] == selectedFilter).toList();
                }

                // 3. Terapkan logika Search / Pencarian
                final query = _searchController.text.toLowerCase();
                if (query.isNotEmpty) {
                  dynamicAlerts = dynamicAlerts.where((a) {
                    final patientName = a['patient'].toString().toLowerCase();
                    final roomName = a['room'].toString().toLowerCase();
                    return patientName.contains(query) || roomName.contains(query);
                  }).toList();
                }

                // Jika data kosong setelah difilter
                if (dynamicAlerts.isEmpty) {
                  return Center(
                    child: Text(
                      'No alerts match your search or filter.', 
                      style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
                    ),
                  );
                }

                // 4. Render List
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  physics: const BouncingScrollPhysics(),
                  itemCount: dynamicAlerts.length,
                  itemBuilder: (context, index) {
                    final alert = dynamicAlerts[index];

                    return _AnimatedListItem(
                      key: ValueKey('${alert['id']}_$index'),
                      index: index,
                      child: Padding(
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
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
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
    if (priority == 'High Critical') {
      priorityColor = Colors.red;
    } else if (priority == 'Medium Alerts') {
      priorityColor = Colors.orange;
    } else if (priority == 'Resolved') {
      priorityColor = Colors.green;
    } else {
      priorityColor = Colors.grey;
    }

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
                          Text(type, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black), maxLines: 1, overflow: TextOverflow.ellipsis),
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

// 櫨 WIDGET TAMBAHAN: Untuk menganimasikan item list secara mandiri
class _AnimatedListItem extends StatefulWidget {
  final Widget child;
  final int index;

  const _AnimatedListItem({super.key, required this.child, required this.index});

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
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3), // Meluncur dari bawah
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    // Staggered effect: memberikan jeda pada item list yang muncul
    Future.delayed(Duration(milliseconds: 50 * widget.index), () {
      if (mounted) {
        _controller.forward();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.child,
      ),
    );
  }
}