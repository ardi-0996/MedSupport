import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/theme_notifier.dart';

class PatientDetailScreen extends StatefulWidget {
  final String patientId;
  final String name;
  final String room;
  final String sex;
  final String age;
  final String bloodPressure;
  final String spO2;
  final String heartRate;
  final String temperature;

  const PatientDetailScreen({
    super.key,
    required this.patientId,
    required this.name,
    required this.room,
    required this.sex,
    required this.age,
    required this.bloodPressure,
    required this.spO2,
    required this.heartRate,
    required this.temperature,
  });

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  final TextEditingController _noteController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  // --- LOGIKA DATA (FIREBASE & UTILS) ---
  
  String _getNurseName(User user) {
    if (user.displayName != null && user.displayName!.isNotEmpty) {
      return user.displayName!;
    }
    if (user.email != null && user.email!.isNotEmpty) {
      String email = user.email!;
      String name = email.split('@')[0];
      name = name.replaceAll('.', ' ');
      List<String> parts = name.split(' ');
      for (int i = 0; i < parts.length; i++) {
        if (parts[i].isNotEmpty) {
          parts[i] = parts[i][0].toUpperCase() + parts[i].substring(1);
        }
      }
      return parts.join(' ');
    }
    return 'Nurse';
  }

  void _showAddNoteBottomSheet() {
    _noteController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildAddNoteBottomSheet(context),
    );
  }

  Widget _buildAddNoteBottomSheet(BuildContext context) {
    final isDark = darkModeNotifier.value;
    final User? user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      return Container(
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[900] : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning, size: 48, color: Colors.orange),
            const SizedBox(height: 16),
            Text('Please login first to add notes', style: TextStyle(fontSize: 16, color: isDark ? Colors.white : Colors.black)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }

    String nurseName = _getNurseName(user);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 20, right: 20, top: 16,
      ),
      child: StatefulBuilder(
        builder: (context, setBottomSheetState) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[700] : Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Observation / Nursing Note', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
              const SizedBox(height: 16),
              TextField(
                controller: _noteController,
                maxLines: 4,
                style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Write clinical details or observations...',
                  hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                  filled: true,
                  fillColor: isDark ? Colors.grey[850] : const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey[300]!),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _saveNote(context, nurseName, setBottomSheetState),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A62E8),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _isLoading
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Save Note', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _saveNote(BuildContext context, String nurseName, StateSetter setBottomSheetState) async {
    if (_noteController.text.trim().isEmpty) return;

    setBottomSheetState(() => _isLoading = true);
    setState(() => _isLoading = true);

    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User is not authenticated");

      final now = DateTime.now();
      
      final docRef = FirebaseFirestore.instance.collection('nursing_notes').doc();
      
      final noteData = {
        'id': docRef.id,
        'patientId': widget.patientId,
        'patientName': widget.name,
        'roomNumber': widget.room,
        'nurseId': user.uid,
        'nurseName': nurseName,
        'content': _noteController.text.trim(),
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      };

      await docRef.set(noteData);

      if (mounted) {
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note saved successfully!'), backgroundColor: Colors.green)
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving note: $e'), backgroundColor: Colors.red)
        );
      }
    } finally {
      if (mounted) {
        setBottomSheetState(() => _isLoading = false);
        setState(() => _isLoading = false);
      }
    }
  }

  // --- FUNGSI TAMBAH HISTORY ---
  void _showAddHistoryDialog(BuildContext context) {
    final conditionController = TextEditingController();
    final isDark = darkModeNotifier.value;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        title: Text('Add Medical History', style: TextStyle(color: isDark ? Colors.white : Colors.black)),
        content: TextField(
          controller: conditionController,
          style: TextStyle(color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            labelText: 'Condition (e.g. Diabetes, Asthma)',
            labelStyle: TextStyle(color: Colors.grey[500]),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A62E8)),
            onPressed: () async {
              if (conditionController.text.trim().isNotEmpty) {
                await FirebaseFirestore.instance.collection('medical_histories').add({
                  'patientId': widget.patientId,
                  'conditionName': conditionController.text.trim(),
                  'createdAt': FieldValue.serverTimestamp(),
                });
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Save', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime date) {
    String hour = date.hour > 12 ? (date.hour - 12).toString() : (date.hour == 0 ? '12' : date.hour.toString());
    String minute = date.minute.toString().padLeft(2, '0');
    String amPm = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $amPm';
  }

  String _formatDateOnly(DateTime date) {
    List<String> months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    String month = months[date.month - 1];
    return '$month ${date.day}, ${date.year}';
  }

  // --- UI BUILDING ---

  @override
  Widget build(BuildContext context) {
    final isDark = darkModeNotifier.value;
    final bgColor = isDark ? Colors.grey[900] : const Color(0xFFFAFAFA);
    final textColor = isDark ? Colors.white : Colors.black;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: textColor, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Patient Detail', style: TextStyle(color: textColor, fontSize: 22, fontWeight: FontWeight.bold)),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: isDark ? Colors.grey[800] : Colors.grey.withOpacity(0.15), height: 1.0),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= PROFILE SECTION =================
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 90, height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.blue.withOpacity(0.1),
                    border: Border.all(color: isDark ? Colors.grey[700]! : Colors.grey.shade200, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      widget.name.isNotEmpty ? widget.name[0].toUpperCase() : 'P',
                      style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.name, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor)),
                      const SizedBox(height: 6),
                      _buildProfileRow('Room', widget.room, isDark),
                      const SizedBox(height: 4),
                      _buildProfileRow('Sex', widget.sex, isDark),
                      const SizedBox(height: 4),
                      _buildProfileRow('Age', '${widget.age} yrs', isDark),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ================= VITALS MONITOR GRID =================
            Row(
              children: [
                Expanded(child: _buildVitalCard(title: 'Blood Pressure', value: widget.bloodPressure, unit: 'mmHg', time: '10 min ago', icon: Icons.timeline, accentColor: Colors.red, valueColor: Colors.red, isDark: isDark)),
                const SizedBox(width: 14),
                Expanded(child: _buildVitalCard(title: 'SpO2', value: widget.spO2, unit: '%', time: '10 min ago', icon: Icons.opacity, accentColor: Colors.green, valueColor: Colors.green, isDark: isDark)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _buildVitalCard(title: 'Heart Rate', value: widget.heartRate, unit: 'bpm', time: '10 min ago', icon: Icons.favorite_border, accentColor: Colors.red, valueColor: Colors.red, isDark: isDark)),
                const SizedBox(width: 14),
                Expanded(child: _buildVitalCard(title: 'Temperature', value: widget.temperature, unit: '°C', time: '10 min ago', icon: Icons.thermostat, accentColor: Colors.green, valueColor: Colors.green, isDark: isDark)),
              ],
            ),
            const SizedBox(height: 24),

            // ================= CURRENT MEDICATION SECTION =================
            _buildCurrentMedicationStream(isDark, textColor),
            const SizedBox(height: 16),

            // ================= MEDICATION HISTORY SECTION =================
            _buildMedicalHistoryStream(isDark, textColor),
            const SizedBox(height: 24),

            // ================= NURSING NOTE SECTION =================
            _buildNursingNoteReviewSection(isDark, textColor),
            
            const SizedBox(height: 40), 
          ],
        ),
      ),
    );
  }

  // --- WIDGET HELPERS ---

  Widget _buildProfileRow(String label, String value, bool isDark) {
    return Row(
      children: [
        SizedBox(width: 55, child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[300] : Colors.black))),
        Text(':   ', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.grey[300] : Colors.black)),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
      ],
    );
  }

  Widget _buildVitalCard({required String title, required String value, required String unit, required String time, required IconData icon, required Color accentColor, required Color valueColor, required bool isDark}) {
    return Container(
      height: 105,
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Row(
          children: [
            Container(width: 4, color: accentColor),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 4.0),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: isDark ? Colors.blue.withOpacity(0.1) : const Color(0xFFEBF3FF), borderRadius: BorderRadius.circular(10)),
                      child: Icon(icon, color: Colors.blue, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.grey[300] : Colors.black), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: valueColor)),
                              if (unit.isNotEmpty) ...[
                                const SizedBox(width: 4),
                                Text(unit, style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.access_time, size: 11, color: Colors.grey.shade500),
                              const SizedBox(width: 4),
                              Text(time, style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionContainer({required Widget child, required bool isDark}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade100, width: 1),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.02), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: child,
    );
  }

  Widget _buildDivider(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Divider(color: isDark ? Colors.grey[800] : Colors.grey.shade100, height: 1, thickness: 1.5),
    );
  }

  Widget _buildMedicationItem({required bool isGiven, required String name, required String schedule, required String statusText, required bool isDark}) {
    return Row(
      children: [
        Icon(isGiven ? Icons.check_circle : Icons.access_time_filled, color: isGiven ? const Color(0xFF1A62E8) : Colors.grey.shade400, size: 24),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
              const SizedBox(height: 2),
              Text(schedule, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.grey[400] : Colors.black87)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: isGiven ? (isDark ? Colors.green.withOpacity(0.15) : const Color(0xFFE8F5E9)) : (isDark ? Colors.blue.withOpacity(0.15) : const Color(0xFFEBF3FF)), borderRadius: BorderRadius.circular(6)),
          child: Text(statusText, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isGiven ? const Color(0xFF2E7D32) : const Color(0xFF1A62E8))),
        ),
      ],
    );
  }

  Widget _buildHistoryChip(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: isDark ? Colors.blue.withOpacity(0.1) : const Color(0xFFEBF3FF), borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          const Icon(Icons.circle, color: Color(0xFF1A62E8), size: 8),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.blue[100] : Colors.black)),
        ],
      ),
    );
  }

  Widget _buildMoreChip(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(color: isDark ? Colors.blue.withOpacity(0.1) : const Color(0xFFEBF3FF), borderRadius: BorderRadius.circular(20)),
      child: const Row(
        children: [
          Icon(Icons.circle, color: Color(0xFF1A62E8), size: 6),
          SizedBox(width: 3),
          Icon(Icons.circle, color: Color(0xFF1A62E8), size: 6),
          SizedBox(width: 3),
          Icon(Icons.circle, color: Color(0xFF1A62E8), size: 6),
        ],
      ),
    );
  }

  // =========================================================================
  // STREAM BUILDER: CURRENT MEDICATION (SINKRON DENGAN ADMIN SCREEN)
  // =========================================================================
  Widget _buildCurrentMedicationStream(bool isDark, Color textColor) {
    return _buildSectionContainer(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Current Medication', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('medications')
                .where('patientId', isEqualTo: widget.patientId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Text('No active medications.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontStyle: FontStyle.italic)),
                );
              }

              var docs = snapshot.data!.docs;
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (context, index) => _buildDivider(isDark),
                itemBuilder: (context, index) {
                  var data = docs[index].data() as Map<String, dynamic>;
                  
                  String medName = data['medication'] ?? 'Unknown Medicine';
                  String dose = data['dose'] ?? '';
                  String freq = data['frequency'] ?? '';
                  String time = data['time'] ?? '';
                  
                  String schedule = '$dose • $freq • $time';
                  
                  String statusText = data['status'] ?? 'Due Now';
                  bool isGiven = statusText.toUpperCase() == 'GIVEN';

                  return _buildMedicationItem(
                    isGiven: isGiven,
                    name: medName,
                    schedule: schedule,
                    statusText: statusText.toUpperCase(),
                    isDark: isDark,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }


  // =========================================================================
  // STREAM BUILDER: MEDICATION HISTORY / CONDITIONS
  // =========================================================================
  Widget _buildMedicalHistoryStream(bool isDark, Color textColor) {
    return _buildSectionContainer(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Medication History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
              GestureDetector(
                onTap: () => _showAddHistoryDialog(context),
                child: const Icon(Icons.add_circle, color: Color(0xFF1A62E8)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('medical_histories')
                .where('patientId', isEqualTo: widget.patientId)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Text('No medical history recorded.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontStyle: FontStyle.italic));
              }

              var docs = snapshot.data!.docs;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    ...docs.map((doc) {
                      var data = doc.data() as Map<String, dynamic>;
                      String conditionName = data['conditionName'] ?? 'Unknown';
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: _buildHistoryChip(conditionName, isDark),
                      );
                    }).toList(),
                    _buildMoreChip(isDark),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // NURSING NOTE GAYA "APP REVIEW" HORIZONTAL
  // =========================================================================

  Widget _buildNursingNoteReviewSection(bool isDark, Color textColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Nursing Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
            Row(
              children: [
                GestureDetector(
                  onTap: () => _showAllNotesBottomSheet(context, isDark, textColor),
                  child: const Text('See All', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1A62E8))),
                ),
                const SizedBox(width: 14),
                ElevatedButton.icon(
                  onPressed: _showAddNoteBottomSheet,
                  icon: const Icon(Icons.add, size: 16, color: Colors.white),
                  label: const Text('Add Note', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1A62E8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('nursing_notes')
              .where('patientId', isEqualTo: widget.patientId)
              .orderBy('createdAt', descending: true) 
              .limit(5)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(height: 150, child: Center(child: CircularProgressIndicator()));
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[850] : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade200),
                ),
                child: Center(child: Text('No nursing notes yet.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]))),
              );
            }

            final notes = snapshot.data!.docs;
            
            return SizedBox(
              height: 160,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none, 
                itemCount: notes.length,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final data = notes[index].data() as Map<String, dynamic>;
                  return _buildReviewCard(data, isDark);
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildReviewCard(Map<String, dynamic> data, bool isDark) {
    final String content = data['content'] ?? '';
    final String nurseName = data['nurseName'] ?? 'Nurse';
    final String createdAt = data['createdAt'] ?? '';
    final DateTime date = DateTime.tryParse(createdAt) ?? DateTime.now();

    return Container(
      width: 290,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade200),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: isDark ? Colors.blue.withOpacity(0.15) : const Color(0xFFEBF3FF),
                child: Text(nurseName[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nurseName, 
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_formatTime(date)} • ${_formatDateOnly(date)}', 
                      style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.grey.shade500)
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Text(
              content,
              style: TextStyle(fontSize: 14, color: isDark ? Colors.grey[300] : Colors.black87, height: 1.4),
              maxLines: 3, 
              overflow: TextOverflow.ellipsis, 
            ),
          ),
        ],
      ),
    );
  }

  void _showAllNotesBottomSheet(BuildContext context, bool isDark, Color textColor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85, 
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.only(top: 16),
              child: Column(
                children: [
                  Center(
                    child: Container(
                      width: 40, height: 4, 
                      decoration: BoxDecoration(color: isDark ? Colors.grey[700] : Colors.grey.shade300, borderRadius: BorderRadius.circular(2))
                    )
                  ),
                  const SizedBox(height: 16),
                  Text('All Nursing Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                  const SizedBox(height: 16),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('nursing_notes')
                          .where('patientId', isEqualTo: widget.patientId)
                          .orderBy('createdAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                        
                        final notes = snapshot.data?.docs ?? [];
                        if (notes.isEmpty) return const Center(child: Text('No notes available.'));

                        return ListView.separated(
                          controller: controller, 
                          padding: const EdgeInsets.all(20),
                          itemCount: notes.length,
                          separatorBuilder: (context, index) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Divider(color: isDark ? Colors.grey[800] : Colors.grey.shade200, height: 1, thickness: 1),
                          ),
                          itemBuilder: (context, index) {
                            final data = notes[index].data() as Map<String, dynamic>;
                            final String content = data['content'] ?? '';
                            final String nurseName = data['nurseName'] ?? 'Nurse';
                            final String createdAt = data['createdAt'] ?? '';
                            final DateTime date = DateTime.tryParse(createdAt) ?? DateTime.now();

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(color: isDark ? Colors.blue.withOpacity(0.15) : const Color(0xFFEBF3FF), borderRadius: BorderRadius.circular(12)),
                                      child: const Icon(Icons.assignment_outlined, color: Color(0xFF1A62E8), size: 24),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 4.0),
                                        child: Text(content, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87, height: 1.4)),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Padding(
                                  padding: const EdgeInsets.only(left: 60.0),
                                  child: Divider(color: isDark ? Colors.grey[800] : Colors.grey.shade200, height: 1, thickness: 1),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    const SizedBox(width: 60),
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: isDark ? Colors.grey[700] : Colors.grey.shade200,
                                      child: Text(nurseName[0].toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black54, fontSize: 18)),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(nurseName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Text(_formatTime(date), style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey.shade600, fontWeight: FontWeight.w500)),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 6.0),
                                              child: Icon(Icons.circle, size: 4, color: isDark ? Colors.grey[500] : Colors.grey.shade400),
                                            ),
                                            Text(_formatDateOnly(date), style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey.shade600, fontWeight: FontWeight.w500)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}