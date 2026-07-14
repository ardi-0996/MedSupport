import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/theme_notifier.dart';
import 'patient_detail_screen.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'all';

  final List<Map<String, String>> _filters = [
    {'label': 'All', 'value': 'all'},
    {'label': 'Active', 'value': 'active'},
    {'label': 'Critical', 'value': 'critical'},
    {'label': 'Pending', 'value': 'pending'},
    {'label': 'Discharged', 'value': 'discharged'},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = darkModeNotifier.value;
    final backgroundColor = isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFC);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            
            // --- HEADER TITLE ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Text(
                'Patients',
                style: TextStyle(
                  fontSize: 28, 
                  fontWeight: FontWeight.bold, 
                  color: textColor, 
                  letterSpacing: -0.5
                ),
              ),
            ),
            const SizedBox(height: 4),

            // --- SEARCH BAR MODEREN ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    if (!isDark)
                      BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                  border: Border.all(color: isDark ? Colors.grey[800]! : Colors.transparent),
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: textColor, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Search patients, rooms...',
                    hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: Icon(Icons.search, color: isDark ? Colors.grey[500] : const Color(0xFF8C93A1), size: 22),
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (value) => setState(() {}),
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // --- FILTER CHIPS KAPSUL ---
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: _filters.map((filter) {
                  return _buildFilterChip(filter['label']!, filter['value']!, isDark);
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // --- LIST PASIEN (FIRESTORE) ---
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('patients')
                    .orderBy('name')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}', style: TextStyle(color: textColor)));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return _buildEmptyState(isDark);
                  }

                  var patients = snapshot.data!.docs;

                  // Logika Filter Status
                  if (_selectedFilter != 'all') {
                    patients = patients.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final status = data['status'] ?? 'active';
                      return status.toLowerCase() == _selectedFilter;
                    }).toList();
                  }

                  // Logika Search
                  if (_searchController.text.isNotEmpty) {
                    final query = _searchController.text.toLowerCase();
                    patients = patients.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final name = data['name']?.toString().toLowerCase() ?? '';
                      final room = data['room']?.toString().toLowerCase() ?? '';
                      return name.contains(query) || room.contains(query);
                    }).toList();
                  }

                  if (patients.isEmpty) {
                    return _buildEmptyState(isDark, title: 'No match found', subtitle: 'Try adjusting your filters or search term');
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(left: 20, right: 20, bottom: 80),
                    physics: const BouncingScrollPhysics(),
                    itemCount: patients.length,
                    itemBuilder: (context, index) {
                      final doc = patients[index];
                      final data = doc.data() as Map<String, dynamic>;
                      
                      return _AnimatedListItem(
                        index: index,
                        child: _buildPatientCard(
                          patientId: doc.id,
                          name: data['name'] ?? 'Unknown Patient',
                          room: data['room'] ?? 'N/A',
                          status: data['status'] ?? 'active',
                          diagnosis: data['diagnosis'] ?? 'No diagnosis',
                          sex: data['sex'] ?? 'N/A',
                          age: data['age']?.toString() ?? 'N/A',
                          bloodPressure: data['bloodPressure'] ?? '120/80',
                          spO2: data['spO2'] ?? '98%',
                          heartRate: data['heartRate'] ?? '72 bpm',
                          temperature: data['temperature'] ?? '36.6°C',
                          isDark: isDark,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Add patient feature coming soon'), backgroundColor: Color(0xFF1A62E8)),
          );
        },
        backgroundColor: const Color(0xFF1A62E8),
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white, size: 26),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, bool isDark) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 10.0),
      child: GestureDetector(
        onTap: () => setState(() => _selectedFilter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1A62E8) : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? Colors.transparent : (isDark ? Colors.grey[800]! : Colors.grey.shade300),
            ),
            boxShadow: [
              if (isSelected && !isDark)
                BoxShadow(color: const Color(0xFF1A62E8).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4)),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? Colors.white : (isDark ? Colors.grey[400] : Colors.grey[600]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPatientCard({
    required String patientId, required String name, 
    required String room, 
    required String status,
    required String diagnosis, 
    required String sex, 
    required String age, 
    required String bloodPressure,
    required String spO2, 
    required String heartRate, 
    required String temperature, 
    required bool isDark,
  }) {
    Color statusColor;
    String statusLabel;
    
    switch (status.toLowerCase()) {
      case 'critical':
        statusColor = const Color(0xFFE83A3A); // Modern Red
        statusLabel = 'Critical';
        break;
      case 'active':
        statusColor = const Color(0xFF00A884); // Modern Green
        statusLabel = 'Active';
        break;
      case 'discharged':
        statusColor = Colors.grey;
        statusLabel = 'Discharged';
        break;
      case 'pending':
        statusColor = const Color(0xFFF09A00); // Modern Orange
        statusLabel = 'Pending';
        break;
      default:
        statusColor = Colors.grey;
        statusLabel = status;
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PatientDetailScreen(
              patientId: patientId, name: name, room: room, sex: sex, age: age,
              bloodPressure: bloodPressure, spO2: spO2, heartRate: heartRate, temperature: temperature,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            if (!isDark)
              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Stack(
          children: [
            // Aksen Garis Sisi Kiri
            Positioned(
              left: 0, top: 0, bottom: 0,
              child: Container(
                width: 5,
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), bottomLeft: Radius.circular(20)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // --- AVATAR SQUIRCLE ---
                  Container(
                    width: 56, height: 56,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.blue.withOpacity(0.15) : const Color(0xFFE2EAFC),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1A62E8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  // --- DATA PASIEN ---
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A)),
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Status Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(isDark ? 0.2 : 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                statusLabel.toUpperCase(),
                                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: statusColor, letterSpacing: 0.5),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        
                        // Ruang dan Demografi
                        Row(
                          children: [
                            Icon(Icons.meeting_room_outlined, size: 14, color: isDark ? Colors.grey[500] : Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text('Rm $room', style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey[400] : Colors.grey[700], fontWeight: FontWeight.w500)),
                            
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(Icons.circle, size: 4, color: Colors.grey[400]), // Separator dot
                            ),
                            
                            Icon(Icons.person_outline, size: 14, color: isDark ? Colors.grey[500] : Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text('$sex, $age y.o', style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey[400] : Colors.grey[700], fontWeight: FontWeight.w500)),
                          ],
                        ),
                        
                        const SizedBox(height: 6),
                        // Diagnosis
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(Icons.monitor_heart_outlined, size: 14, color: isDark ? Colors.grey[500] : Colors.grey[600]),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                diagnosis,
                                style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                maxLines: 1, overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, {String title = 'No patients found', String subtitle = 'Add a new patient to get started'}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: isDark ? Colors.grey[850] : Colors.blue.withOpacity(0.05), shape: BoxShape.circle),
            child: Icon(Icons.personal_injury_rounded, size: 54, color: isDark ? Colors.grey[600] : const Color(0xFF1A62E8).withOpacity(0.5)),
          ),
          const SizedBox(height: 20),
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A))),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 14)),
        ],
      ),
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