import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; 
import 'package:cloud_firestore/cloud_firestore.dart';
import '../firebase/firebase_service.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Overdue', 'Due Now', 'Due Soon', 'Completed'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _getCurrentNurseName() {
    final user = FirebaseService.getCurrentUser();
    if (user != null) {
      String name = user.displayName ?? user.email?.split('@')[0] ?? 'Nurse Staff';
      return name[0].toUpperCase() + name.substring(1);
    }
    return 'Nurse Staff';
  }

  // --- FUNGSI KONFIRMASI PEMBERIAN OBAT ---
  Future<void> _showConfirmationDialog(String docId, Map<String, dynamic> data) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFF09A00), size: 28),
              const SizedBox(width: 10),
              Text('Confirm Action', style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 18)),
            ],
          ),
          content: RichText(
            text: TextSpan(
              style: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey[700], fontSize: 15, height: 1.4),
              children: [
                const TextSpan(text: 'Are you sure you want to administer '),
                TextSpan(text: '${data['medication']} ', style: const TextStyle(fontWeight: FontWeight.bold)),
                const TextSpan(text: 'to '),
                TextSpan(text: '${data['name']}?', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('Cancel', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A62E8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _markAsAdministered(docId, data);
              },
              child: const Text('Confirm', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  // --- FUNGSI UPDATE STATUS DATA KE FIRESTORE ---
  Future<void> _markAsAdministered(String docId, Map<String, dynamic> data) async {
    String currentTime = DateFormat('hh:mm a').format(DateTime.now());
    String nurseName = _getCurrentNurseName();

    try {
      await FirebaseService.administerMedication(
        medicationId: docId,
        nurseName: nurseName,
        time: currentTime,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(child: Text('${data['medication']} successfully administered.')),
              ],
            ),
            backgroundColor: const Color(0xFF00A884),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFC);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Text('Medications', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -0.5)),
            ),
            const SizedBox(height: 4),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                  border: Border.all(color: isDark ? Colors.grey[800]! : Colors.transparent),
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: textColor, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Search patient or medication...',
                    hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                    prefixIcon: Padding(padding: const EdgeInsets.only(left: 8.0), child: Icon(Icons.search, color: isDark ? Colors.grey[500] : const Color(0xFF8C93A1), size: 22)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                ),
              ),
            ),
            const SizedBox(height: 16),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: _filters.map((filter) => _buildFilterChip(filter, isDark)).toList(),
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseService.getMedicationsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
                  }
                  
                  if (snapshot.hasError) {
                    return Center(child: Text('Error loading data', style: TextStyle(color: textColor)));
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return _buildEmptyState(isDark);
                  }

                  List<QueryDocumentSnapshot> filteredList = snapshot.data!.docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    
                    if (_selectedFilter != 'All' && data['status'] != _selectedFilter) return false;
                    
                    if (_searchQuery.isNotEmpty) {
                      final query = _searchQuery.toLowerCase();
                      final name = (data['name'] ?? '').toString().toLowerCase();
                      final medication = (data['medication'] ?? '').toString().toLowerCase();
                      return name.contains(query) || medication.contains(query);
                    }
                    return true;
                  }).toList();

                  if (filteredList.isEmpty) {
                    return _buildEmptyState(isDark);
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.only(left: 20, right: 20, bottom: 80),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredList.length,
                    itemBuilder: (context, index) {
                      final doc = filteredList[index];
                      final data = doc.data() as Map<String, dynamic>;

                      return _AnimatedListItem(
                        key: ValueKey(doc.id),
                        index: index,
                        child: _buildMedicationCard(doc.id, data, isDark),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isDark) {
    final isSelected = _selectedFilter == label;
    return Padding(
      padding: const EdgeInsets.only(right: 10.0),
      child: GestureDetector(
        onTap: () => setState(() => _selectedFilter = label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF1A62E8) : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: isSelected ? Colors.transparent : (isDark ? Colors.grey[800]! : Colors.grey.shade300)),
            boxShadow: [if (isSelected && !isDark) BoxShadow(color: const Color(0xFF1A62E8).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          child: Text(
            label,
            style: TextStyle(fontSize: 14, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500, color: isSelected ? Colors.white : (isDark ? Colors.grey[400] : Colors.grey[600])),
          ),
        ),
      ),
    );
  }

  Widget _buildMedicationCard(String docId, Map<String, dynamic> data, bool isDark) {
    Color statusColor;
    String status = data['status'] ?? 'Due Now';
    
    switch (status) {
      case 'Overdue': statusColor = const Color(0xFFE83A3A); break;
      case 'Due Now': statusColor = const Color(0xFFF09A00); break;
      case 'Completed': statusColor = const Color(0xFF00A884); break;
      default: statusColor = const Color(0xFF1A62E8); 
    }

    String name = data['name'] ?? 'Unknown';
    String initial = data['initial'] ?? (name.isNotEmpty ? name[0].toUpperCase() : '?');

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0, top: 0, bottom: 0,
            child: Container(
              width: 5,
              decoration: BoxDecoration(color: statusColor, borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), bottomLeft: Radius.circular(20))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(color: isDark ? Colors.blue.withOpacity(0.15) : const Color(0xFFE2EAFC), borderRadius: BorderRadius.circular(14)),
                      child: Center(child: Text(initial, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1A62E8)))),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A)), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.meeting_room_rounded, size: 14, color: isDark ? Colors.grey[500] : Colors.grey[600]),
                              const SizedBox(width: 4),
                              Text('${data['room'] ?? '-'} • ${data['bed'] ?? '-'}', style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey[400] : Colors.grey[600], fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: statusColor.withOpacity(isDark ? 0.2 : 0.1), borderRadius: BorderRadius.circular(10)),
                          child: Text(status.toUpperCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: statusColor, letterSpacing: 0.5)),
                        ),
                        const SizedBox(height: 6),
                        Text(data['time'] ?? '--:--', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.grey[400] : Colors.grey[700])),
                      ],
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12.0),
                  child: Divider(color: isDark ? Colors.grey[800] : Colors.grey.shade100, height: 1, thickness: 1),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: isDark ? Colors.grey[850] : const Color(0xFFF5F7FA), borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.medication_rounded, color: isDark ? Colors.grey[400] : Colors.grey[700], size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['medication'] ?? 'Unknown Med', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A)), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text('${data['dose'] ?? '-'} • ${data['frequency'] ?? '-'}', style: TextStyle(fontSize: 12.5, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                          
                          if (status == 'Completed' && data['administeredBy'] != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.check_circle, size: 12, color: Color(0xFF00A884)),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'Given by ${data['administeredBy']} at ${data['administeredTime']}',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF00A884), fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ]
                        ],
                      ),
                    ),
                    
                    if (status != 'Completed')
                      InkWell(
                        onTap: () => _showConfirmationDialog(docId, data),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(color: const Color(0xFF1A62E8).withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
                          child: const Text('Administer', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1A62E8))),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: isDark ? Colors.grey[850] : Colors.blue.withOpacity(0.05), shape: BoxShape.circle),
            child: Icon(Icons.medical_information_rounded, size: 54, color: isDark ? Colors.grey[600] : const Color(0xFF1A62E8).withOpacity(0.5)),
          ),
          const SizedBox(height: 20),
          Text('No medications found', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A))),
          const SizedBox(height: 8),
          Text('Try adjusting your search or filters.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 14)),
        ],
      ),
    );
  }
}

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
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    Future.delayed(Duration(milliseconds: 40 * widget.index), () { if (mounted) _controller.forward(); });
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
      child: SlideTransition(position: _slideAnimation, child: widget.child)
    ); 
  }
}