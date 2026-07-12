import 'package:flutter/material.dart';
import 'alerts_screen.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  String selectedFilter = 'Due Now';

  final List<Map<String, dynamic>> allMedications = [
    {'initial': 'EL', 'name': 'El Matot', 'room': 'Room 1.2.3', 'bed': 'Bed A', 'medication': 'Cyanide', 'dose': '1 Sdm', 'frequency': 'every 6 hours', 'status': 'Due Now', 'time': '12:00 PM'},
    {'initial': 'EL', 'name': 'El Matot', 'room': 'Room 1.2.3', 'bed': 'Bed A', 'medication': 'Cyanide', 'dose': '1 Sdm', 'frequency': 'every 6 hours', 'status': 'Due Soon', 'time': '02:00 PM'},
    {'initial': 'EL', 'name': 'El Matot', 'room': 'Room 1.2.3', 'bed': 'Bed A', 'medication': 'Cyanide', 'dose': '1 Sdm', 'frequency': 'every 6 hours', 'status': 'Overdue', 'time': '08:00 AM'},
    {'initial': 'EL', 'name': 'El Matot', 'room': 'Room 1.2.3', 'bed': 'Bed A', 'medication': 'Cyanide', 'dose': '1 Sdm', 'frequency': 'every 6 hours', 'status': 'Completed', 'time': '06:00 AM'},
    {'initial': 'EL', 'name': 'El Matot', 'room': 'Room 1.2.3', 'bed': 'Bed A', 'medication': 'Cyanide', 'dose': '1 Sdm', 'frequency': 'every 6 hours', 'status': 'Due Now', 'time': '12:00 PM'},
    {'initial': 'EL', 'name': 'El Matot', 'room': 'Room 1.2.3', 'bed': 'Bed A', 'medication': 'Cyanide', 'dose': '1 Sdm', 'frequency': 'every 6 hours', 'status': 'Due Now', 'time': '12:00 PM'},
  ];

  List<Map<String, dynamic>> get filteredMedications {
    if (selectedFilter == 'All Medications') return allMedications;
    return allMedications.where((m) => m['status'] == selectedFilter).toList();
  }

  int get dueNowCount => allMedications.where((m) => m['status'] == 'Due Now').length;
  int get dueSoonCount => allMedications.where((m) => m['status'] == 'Due Soon').length;
  int get completedCount => allMedications.where((m) => m['status'] == 'Completed').length;
  int get overdueCount => allMedications.where((m) => m['status'] == 'Overdue').length;

  @override
  Widget build(BuildContext context) {
    // 🔥 Pendeteksi Dark Mode
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Medication',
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
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: TextField(
                style: TextStyle(color: isDark ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  hintText: 'Search by name, room or MRN...',
                  hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                  prefixIcon: Icon(Icons.search, color: isDark ? Colors.grey[500] : Colors.grey[400]),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(child: _buildStatCard('Due Now', dueNowCount.toString(), Colors.blue, isDark)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Due Soon', dueSoonCount.toString(), Colors.orange, isDark)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Completed', completedCount.toString(), Colors.green, isDark)),
                const SizedBox(width: 8),
                Expanded(child: _buildStatCard('Overdue', overdueCount.toString(), Colors.red, isDark)),
              ],
            ),
            const SizedBox(height: 20),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterTab('Due Now', isDark),
                  const SizedBox(width: 8),
                  _buildFilterTab('Due Soon', isDark),
                  const SizedBox(width: 8),
                  _buildFilterTab('Overdue', isDark),
                  const SizedBox(width: 8),
                  _buildFilterTab('All Medications', isDark),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Text(
              '${filteredMedications.length} medications found',
              style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600]),
            ),
            const SizedBox(height: 12),

            ...filteredMedications.map((med) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: _buildMedicationCard(
                    initial: med['initial'],
                    name: med['name'],
                    room: med['room'],
                    bed: med['bed'],
                    medication: med['medication'],
                    dose: med['dose'],
                    frequency: med['frequency'],
                    status: med['status'],
                    isDark: isDark,
                  ),
                )),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 9, color: isDark ? Colors.grey[400] : Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label, bool isDark) {
    bool isActive = selectedFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() => selectedFilter = label);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? Colors.blue : (isDark ? Colors.grey[850] : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isActive ? Colors.blue : (isDark ? Colors.grey[700]! : Colors.grey[300]!)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isActive ? Colors.white : (isDark ? Colors.grey[300] : Colors.grey[600]),
          ),
        ),
      ),
    );
  }

  Widget _buildMedicationCard({
    required String initial, required String name, required String room, required String bed, 
    required String medication, required String dose, required String frequency, 
    required String status, required bool isDark,
  }) {
    Color statusColor;
    if (status == 'Due Now') statusColor = Colors.blue;
    else if (status == 'Due Soon') statusColor = Colors.orange;
    else if (status == 'Completed') statusColor = Colors.green;
    else statusColor = Colors.red;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.08), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: isDark ? Colors.grey[700] : Colors.grey[200],
            child: Text(initial, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.grey[600])),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 2),
                Text('$room - $bed', style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                const SizedBox(height: 2),
                Text(medication, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: isDark ? Colors.white : Colors.black)),
                Text('$dose - $frequency', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (status == 'Completed')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                  child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                )
              else
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      final index = allMedications.indexWhere((m) => m['medication'] == medication && m['status'] == status);
                      if (index != -1) allMedications[index]['status'] = 'Completed';
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Medication marked as Given!'), backgroundColor: Colors.green),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    minimumSize: const Size(80, 28),
                  ),
                  child: const Text('Mark Given', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              const SizedBox(height: 4),
              if (status != 'Completed')
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                  child: Text(status, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}