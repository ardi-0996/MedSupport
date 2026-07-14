// lib/screens/admin_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../firebase/firebase_service.dart';
import '../utils/theme_notifier.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  // --- Controller Form Pasien ---
  final _patientNameCtrl = TextEditingController();
  final _patientRoomCtrl = TextEditingController();
  final _patientConditionCtrl = TextEditingController();
  final _patientAgeCtrl = TextEditingController(); 
  String _selectedStatus = 'active';
  String _selectedSex = 'Male'; 

  // --- State Tanda Vital (Alert Test & Slider Real-time) ---
  String? _selectedPatientId; 
  double _heartRate = 75.0; 
  double _spO2 = 98.0;      
  double _temp = 36.5;      
  double _systolic = 120.0; 
  double _diastolic = 80.0; 
  bool _isAutoSaving = false;

  // --- State & Controller Form Obat (Diselaraskan dengan Schema Database) ---
  String? _selectedMedPatientId;
  String? _selectedMedPatientName;
  String? _selectedMedPatientRoom;
  final _medNameCtrl = TextEditingController();
  final _medDosageCtrl = TextEditingController();
  final _medBedCtrl = TextEditingController();         
  final _medFrequencyCtrl = TextEditingController();   
  TimeOfDay _selectedTime = TimeOfDay.now();

  // --- Controller Form Akun Staff Baru ---
  final _staffNameCtrl = TextEditingController();
  final _staffEmailCtrl = TextEditingController();
  final _staffPasswordCtrl = TextEditingController();
  String _selectedRole = 'nurse';
  bool _isCreatingAccount = false;

  @override
  void dispose() {
    _patientNameCtrl.dispose();
    _patientRoomCtrl.dispose();
    _patientConditionCtrl.dispose();
    _patientAgeCtrl.dispose(); 
    _medNameCtrl.dispose();
    _medDosageCtrl.dispose();
    _medBedCtrl.dispose();
    _medFrequencyCtrl.dispose();
    _staffNameCtrl.dispose();
    _staffEmailCtrl.dispose();
    _staffPasswordCtrl.dispose();
    super.dispose();
  }

  // --- FUNGSI LOGOUT ADMIN ---
  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/login');
  }

  // --- FUNGSI AUTO-SAVE TANDA VITAL REAL-TIME ---
  Future<void> _autoSaveVitalsToFirebase() async {
    if (_selectedPatientId == null) return;
    
    setState(() => _isAutoSaving = true);
    try {
      await FirebaseService.firestore.collection('patients').doc(_selectedPatientId).update({
        'heartRate': '${_heartRate.toInt()} bpm',
        'spO2': '${_spO2.toInt()}%', 
        'temperature': _temp.toStringAsFixed(1), 
        'bloodPressure': '${_systolic.toInt()}/${_diastolic.toInt()}',
      });
    } catch (e) {
      _showSnackBar('Gagal sinkronisasi data!', Colors.red);
    } finally {
      setState(() => _isAutoSaving = false);
    }
  }

  // --- PARSE DATA PASIEN KE SLIDER SAAT DIPILIH ---
  void _syncSlidersWithDatabase(Map<String, dynamic> data) {
    try {
      String hrStr = data['heartRate'] ?? '75 bpm';
      _heartRate = double.tryParse(hrStr.replaceAll(RegExp(r'[^0-9]'), '')) ?? 75.0;

      String spO2Str = data['spO2'] ?? data['sp02'] ?? '98%'; 
      _spO2 = double.tryParse(spO2Str.replaceAll(RegExp(r'[^0-9]'), '')) ?? 98.0;

      String tempStr = data['temperature'] ?? '36.5';
      _temp = double.tryParse(tempStr.replaceAll(RegExp(r'[^0-9.]'), '')) ?? 36.5;

      String bpStr = data['bloodPressure'] ?? '120/80';
      List<String> bpParts = bpStr.split('/');
      if (bpParts.length == 2) {
        _systolic = double.tryParse(bpParts[0]) ?? 120.0;
        _diastolic = double.tryParse(bpParts[1]) ?? 80.0;
      }
    } catch (e) {}
  }

  // --- KLIK SIMPAN JADWAL OBAT ---
  Future<void> _submitMedication() async {
    if (_selectedMedPatientId == null || 
        _medNameCtrl.text.isEmpty || 
        _medDosageCtrl.text.isEmpty || 
        _medBedCtrl.text.isEmpty || 
        _medFrequencyCtrl.text.isEmpty) {
      _showSnackBar('Semua kolom data jadwal obat wajib diisi!', Colors.red); 
      return;
    }
    
    try {
      final period = _selectedTime.period == DayPeriod.am ? 'AM' : 'PM';
      final hourOfPeriod = _selectedTime.hourOfPeriod == 0 ? 12 : _selectedTime.hourOfPeriod;
      final formattedTime = "${hourOfPeriod.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')} $period";

      await FirebaseService.firestore.collection('medications').add({
        'patientId': _selectedMedPatientId, // 🔥 BARIS INI YANG DITAMBAHKAN
        'name': _selectedMedPatientName,                  
        'room': _selectedMedPatientRoom,                  
        'bed': _medBedCtrl.text.trim(),                  
        'medication': _medNameCtrl.text.trim(),           
        'dose': _medDosageCtrl.text.trim(),               
        'frequency': _medFrequencyCtrl.text.trim(),       
        'time': formattedTime,                            
        'status': 'Due Now',                              
      });

      _showSnackBar('Jadwal obat berhasil dibuat!', Colors.green);
      
      _medNameCtrl.clear(); 
      _medDosageCtrl.clear();
      _medBedCtrl.clear();
      _medFrequencyCtrl.clear();
      setState(() { 
        _selectedTime = TimeOfDay.now(); 
        _selectedMedPatientId = null; 
      });
    } catch (e) {
      _showSnackBar('Gagal menyimpan jadwal: $e', Colors.red);
    }
  }

  // --- KLIK BUAT AKUN STAFF BARU ---
  Future<void> _createStaffAccount() async {
    final name = _staffNameCtrl.text.trim();
    final email = _staffEmailCtrl.text.trim();
    final password = _staffPasswordCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || password.length < 6) {
      _showSnackBar('Lengkapi data! Password minimal 6 karakter.', Colors.red);
      return;
    }

    setState(() => _isCreatingAccount = true);
    try {
      FirebaseApp tempApp = await Firebase.initializeApp(name: 'TemporaryRegisterApp', options: Firebase.app().options);
      UserCredential userCredential = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(email: email, password: password);
      final uid = userCredential.user!.uid;
      await userCredential.user!.updateDisplayName(name);
      await FirebaseService.firestore.collection('users').doc(uid).set({
        'name': name, 'email': email, 'role': _selectedRole, 'createdAt': FieldValue.serverTimestamp(),
      });
      await tempApp.delete();
      _showSnackBar('Akun $_selectedRole berhasil dibuat!', Colors.green);
      _staffNameCtrl.clear(); _staffEmailCtrl.clear(); _staffPasswordCtrl.clear();
      setState(() => _selectedRole = 'nurse');
    } catch (e) {
      _showSnackBar('Gagal membuat akun: $e', Colors.red);
    } finally {
      setState(() => _isCreatingAccount = false);
    }
  }

  // --- KLIK SIMPAN PASIEN BARU ---
  Future<void> _submitPatient() async {
    if (_patientNameCtrl.text.isEmpty || _patientRoomCtrl.text.isEmpty || _patientAgeCtrl.text.isEmpty) {
      _showSnackBar('Nama, Kamar, dan Umur pasien wajib diisi!', Colors.red); 
      return;
    }
    try {
      await FirebaseService.firestore.collection('patients').add({
        'name': _patientNameCtrl.text.trim(),
        'room': _patientRoomCtrl.text.trim(),
        'diagnosis': _patientConditionCtrl.text.trim(),
        'status': _selectedStatus,
        'sex': _selectedSex, 
        'age': _patientAgeCtrl.text.trim(), 
        'heartRate': '75 bpm',
        'spO2': '98%', 
        'temperature': '36.5',
        'bloodPressure': '120/80',
      });
      _showSnackBar('Data pasien berhasil didaftarkan!', Colors.green);
      _patientNameCtrl.clear(); 
      _patientRoomCtrl.clear(); 
      _patientConditionCtrl.clear();
      _patientAgeCtrl.clear();
      setState(() {
        _selectedStatus = 'active';
        _selectedSex = 'Male';
      });
    } catch (e) {
      _showSnackBar('Gagal menyimpan: $e', Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = darkModeNotifier.value;
    final backgroundColor = isDark ? const Color(0xFF121212) : const Color(0xFFF9FAFC);
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: cardColor, elevation: 0,
          title: Text('Admin Panel', style: GoogleFonts.poppins(color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
          actions: [IconButton(icon: const Icon(Icons.logout, color: Colors.redAccent), tooltip: 'Logout', onPressed: _logout)],
          bottom: TabBar(
            isScrollable: true, labelColor: const Color(0xFF1A62E8),
            unselectedLabelColor: isDark ? Colors.grey[500] : Colors.grey[600],
            indicatorColor: const Color(0xFF1A62E8), indicatorWeight: 3,
            labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 13),
            tabs: const [
              Tab(icon: Icon(Icons.person_add), text: 'Data Pasien'),
              Tab(icon: Icon(Icons.monitor_heart), text: 'Tanda Vital'),
              Tab(icon: Icon(Icons.add_task), text: 'Jadwal Obat'),
              Tab(icon: Icon(Icons.manage_accounts), text: 'Akun Staff'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPatientForm(cardColor, textColor, isDark),
            _buildVitalsForm(cardColor, textColor, isDark), 
            _buildMedicationForm(cardColor, textColor, isDark),
            _buildStaffAccountForm(cardColor, textColor, isDark), 
          ],
        ),
      ),
    );
  }

  // =========================================================
  // TAB 1: PENDAFTARAN PASIEN BARU 
  // =========================================================
  Widget _buildPatientForm(Color cardColor, Color textColor, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pendaftaran Pasien Baru', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 20),
            _buildTextField(_patientNameCtrl, 'Nama Lengkap Pasien', Icons.person, isDark),
            const SizedBox(height: 16),
            _buildTextField(_patientRoomCtrl, 'Nomor Kamar (cth: Room 102)', Icons.bed_outlined, isDark),
            const SizedBox(height: 16),
            _buildTextField(_patientConditionCtrl, 'Diagnosis Medis', Icons.medical_services_outlined, isDark),
            const SizedBox(height: 16),
            _buildTextField(_patientAgeCtrl, 'Umur Pasien', Icons.cake_outlined, isDark, keyboardType: TextInputType.number),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedSex, 
              dropdownColor: cardColor, 
              style: TextStyle(color: textColor), 
              decoration: _inputDecoration('Jenis Kelamin', Icons.wc_outlined, isDark),
              items: const [
                DropdownMenuItem(value: 'Male', child: Text('Male (Laki-laki)')), 
                DropdownMenuItem(value: 'Female', child: Text('Female (Perempuan)')),
              ],
              onChanged: (val) { if (val != null) setState(() => _selectedSex = val); },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedStatus, dropdownColor: cardColor, style: TextStyle(color: textColor), decoration: _inputDecoration('Status Pasien', Icons.flag_outlined, isDark),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('Active (Normal)')), DropdownMenuItem(value: 'critical', child: Text('Critical (Kritis)')),
                DropdownMenuItem(value: 'pending', child: Text('Pending Check')), DropdownMenuItem(value: 'discharged', child: Text('Discharged (Pulang)')),
              ],
              onChanged: (val) { if (val != null) setState(() => _selectedStatus = val); },
            ),
            const SizedBox(height: 30), 
            _buildSaveButton('Daftarkan Pasien Baru', _submitPatient),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // TAB 2: UPDATE TANDA VITAL 
  // =========================================================
  Widget _buildVitalsForm(Color cardColor, Color textColor, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1A62E8).withOpacity(0.3), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Real-time Vitals Control', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                if (_isAutoSaving) 
                   const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 8),
            Text('Pilih pasien. Nilai akan otomatis tersimpan saat Anda melepaskan slider.', style: GoogleFonts.poppins(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),
            const SizedBox(height: 20),

            StreamBuilder<QuerySnapshot>(
              stream: FirebaseService.firestore.collection('patients').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                List<DropdownMenuItem<String>> patientItems = snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return DropdownMenuItem<String>(value: doc.id, child: Text('${data['name']} - ${data['room']}', overflow: TextOverflow.ellipsis));
                }).toList();

                return DropdownButtonFormField<String>(
                  value: _selectedPatientId,
                  dropdownColor: cardColor,
                  isExpanded: true,
                  style: TextStyle(color: textColor),
                  decoration: _inputDecoration('Pilih Pasien', Icons.person_search, isDark),
                  items: patientItems,
                  onChanged: (val) {
                    if (val != null) {
                      final selectedData = snapshot.data!.docs.firstWhere((doc) => doc.id == val).data() as Map<String, dynamic>;
                      setState(() {
                        _selectedPatientId = val;
                        _syncSlidersWithDatabase(selectedData);
                      });
                    }
                  },
                  hint: const Text("Pilih data pasien..."),
                );
              },
            ),
            
            const Divider(height: 30),
            
            _buildSlider(
              label: "Heart Rate", value: _heartRate, min: 40, max: 180, unit: "bpm", activeColor: Colors.redAccent, isDark: isDark, textColor: textColor, 
              onChanged: (val) => setState(() => _heartRate = val),
              onChangeEnd: (val) => _autoSaveVitalsToFirebase(),
            ),
            
            _buildSlider(
              label: "SpO2 (Oksigen)", value: _spO2, min: 70, max: 100, unit: "%", activeColor: Colors.blueAccent, isDark: isDark, textColor: textColor, 
              onChanged: (val) => setState(() => _spO2 = val),
              onChangeEnd: (val) => _autoSaveVitalsToFirebase(),
            ),
            
            _buildSlider(
              label: "Temperature", value: _temp, min: 34.0, max: 42.0, unit: "°C", activeColor: Colors.orange, isDark: isDark, textColor: textColor, 
              onChanged: (val) => setState(() => _temp = double.parse(val.toStringAsFixed(1))),
              onChangeEnd: (val) => _autoSaveVitalsToFirebase(),
            ),

            const SizedBox(height: 10),
            Text('Blood Pressure (Systolic/Diastolic)', style: GoogleFonts.poppins(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[700])),
            Row(
              children: [
                Expanded(child: Slider(
                  value: _systolic, min: 80, max: 200, divisions: 120, activeColor: Colors.purpleAccent, label: _systolic.toInt().toString(), 
                  onChanged: (val) => setState(() => _systolic = val),
                  onChangeEnd: (val) => _autoSaveVitalsToFirebase(),
                )),
                Expanded(child: Slider(
                  value: _diastolic, min: 50, max: 130, divisions: 80, activeColor: Colors.purple[300], label: _diastolic.toInt().toString(), 
                  onChanged: (val) => setState(() => _diastolic = val),
                  onChangeEnd: (val) => _autoSaveVitalsToFirebase(),
                )),
              ],
            ),
            Center(child: Text('BP: ${_systolic.toInt()}/${_diastolic.toInt()} mmHg', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: textColor))),
            
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(30)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_done, color: Colors.green, size: 18),
                    const SizedBox(width: 8),
                    Text('Auto-Sync Aktif', style: GoogleFonts.poppins(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlider({
    required String label, required double value, required double min, required double max, 
    required String unit, required Color activeColor, required bool isDark, required Color textColor, 
    required ValueChanged<double> onChanged, required ValueChanged<double> onChangeEnd
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: GoogleFonts.poppins(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[700])),
            Text('${value.toStringAsFixed(value == value.toInt() ? 0 : 1)} $unit', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: textColor)),
          ],
        ),
        Slider(
          value: value, min: min, max: max, activeColor: activeColor, inactiveColor: isDark ? Colors.grey[800] : Colors.grey[300], 
          onChanged: onChanged, onChangeEnd: onChangeEnd,
        ),
      ],
    );
  }

  // =========================================================
  // TAB 3: FORM JADWAL OBAT
  // =========================================================
  Widget _buildMedicationForm(Color cardColor, Color textColor, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Buat Jadwal Konsumsi Obat', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 20),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseService.firestore.collection('patients').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                List<DropdownMenuItem<String>> patientItems = snapshot.data!.docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return DropdownMenuItem<String>(value: doc.id, child: Text('${data['name']} - ${data['room']}', overflow: TextOverflow.ellipsis));
                }).toList();
                return DropdownButtonFormField<String>(
                  value: _selectedMedPatientId, dropdownColor: cardColor, isExpanded: true, style: TextStyle(color: textColor),
                  decoration: _inputDecoration('Pilih Pasien', Icons.person_search, isDark), items: patientItems,
                  onChanged: (val) {
                    if (val != null) {
                      final data = snapshot.data!.docs.firstWhere((doc) => doc.id == val).data() as Map<String, dynamic>;
                      setState(() { _selectedMedPatientId = val; _selectedMedPatientName = data['name']; _selectedMedPatientRoom = data['room']; });
                    }
                  },
                );
              },
            ),
            const SizedBox(height: 16), 
            _buildTextField(_medBedCtrl, 'Nomor Kasur / Bed (cth: Bed 1)', Icons.airline_seat_flat_angled, isDark),
            const SizedBox(height: 16), 
            _buildTextField(_medNameCtrl, 'Nama Obat (cth: paracetamol)', Icons.medication_liquid, isDark),
            const SizedBox(height: 16), 
            _buildTextField(_medDosageCtrl, 'Dosis Obat (cth: 500 mg)', Icons.scale_outlined, isDark),
            const SizedBox(height: 16), 
            _buildTextField(_medFrequencyCtrl, 'Frekuensi Obat (cth: 3x a day)', Icons.loop_outlined, isDark),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: Text("Jam Pemberian Obat", style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[700], fontSize: 12)),
              subtitle: Text(_selectedTime.format(context), style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold)),
              trailing: const Icon(Icons.access_time, color: Color(0xFF1A62E8)),
              shape: RoundedRectangleBorder(side: BorderSide(color: isDark ? Colors.grey[800]! : Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
              onTap: () async { final time = await showTimePicker(context: context, initialTime: _selectedTime); if (time != null) setState(() => _selectedTime = time); },
            ),
            const SizedBox(height: 30), 
            _buildSaveButton('Jadwalkan Obat', _submitMedication),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // TAB 4: REGISTRASI AKUN STAFF
  // =========================================================
  Widget _buildStaffAccountForm(Color cardColor, Color textColor, bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shield_outlined, color: Color(0xFF1A62E8)), const SizedBox(width: 8),
                Text('Registrasi Akun Staff', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
              ],
            ),
            const SizedBox(height: 20),
            _buildTextField(_staffNameCtrl, 'Nama Lengkap Staff', Icons.badge_outlined, isDark),
            const SizedBox(height: 16), _buildTextField(_staffEmailCtrl, 'Email Login', Icons.email_outlined, isDark, keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 16), _buildTextField(_staffPasswordCtrl, 'Password Login (Min 6 Karakter)', Icons.lock_outline, isDark, obscureText: true),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedRole, dropdownColor: cardColor, style: TextStyle(color: textColor), decoration: _inputDecoration('Hak Akses (Role)', Icons.admin_panel_settings_outlined, isDark),
              items: const [
                DropdownMenuItem(value: 'nurse', child: Text('Perawat (Akses Dashboard)')), DropdownMenuItem(value: 'admin', child: Text('Admin (Akses Input & Setting)')),
              ],
              onChanged: (val) { if (val != null) setState(() => _selectedRole = val); },
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A62E8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: _isCreatingAccount ? null : _createStaffAccount,
                child: _isCreatingAccount ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text('Buat Akun $_selectedRole', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, bool isDark, {bool obscureText = false, TextInputType keyboardType = TextInputType.text}) {
    return TextField(
      controller: ctrl, obscureText: obscureText, keyboardType: keyboardType,
      style: TextStyle(color: darkModeNotifier.value ? Colors.white : Colors.black),
      decoration: _inputDecoration(label, icon, isDark),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon, bool isDark) {
    return InputDecoration(
      labelText: label, labelStyle: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 14),
      prefixIcon: Icon(icon, color: const Color(0xFF1A62E8), size: 20), filled: true, fillColor: isDark ? const Color(0xFF181818) : const Color(0xFFF5F7FA),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.grey[850]! : Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1A62E8), width: 1.5)),
    );
  }

  Widget _buildSaveButton(String label, VoidCallback onPressed) {
    return SizedBox(width: double.infinity, height: 52, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A62E8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0), onPressed: onPressed, child: Text(label, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))));
  }
}