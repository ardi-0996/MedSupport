import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_detail_screen.dart';
import 'package:medical_support/firebase/firebase_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // Fungsi pembantu untuk mengubah Timestamp Firebase menjadi format Jam:Menit (HH:mm)
  String _formatDateTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    DateTime dateTime = timestamp.toDate();
    String hour = dateTime.hour.toString().padLeft(2, '0');
    String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 PERBAIKAN 1: Pindahkan currentUser ke dalam build agar selalu dievaluasi secara realtime
    final User? currentUser = FirebaseService.getCurrentUser();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          'Chat',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(icon: Icon(Icons.search, color: isDark ? Colors.grey[400] : Colors.grey), onPressed: () {}),
          IconButton(icon: Icon(Icons.more_vert, color: isDark ? Colors.grey[400] : Colors.grey), onPressed: () {}),
        ],
      ),
      body: currentUser == null
          ? Center(child: Text('Please login first', style: TextStyle(color: isDark ? Colors.white : Colors.black)))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chat_rooms')
                  .where('users', arrayContains: currentUser.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error loading chats', style: TextStyle(color: isDark ? Colors.white : Colors.black)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 80, color: isDark ? Colors.grey[700] : Colors.grey[300]),
                        const SizedBox(height: 16),
                        Text('No recent chats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.grey[400] : Colors.grey[600])),
                        const SizedBox(height: 8),
                        Text('Click the + button to start messaging', style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[500])),
                      ],
                    ),
                  );
                }

                // 🔥 PERBAIKAN 2: Gandakan dokumen ke dalam List baru (mutable) agar tidak terkena UnsupportedError saat di-sort
                var chatRooms = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);

                // Urutkan chat berdasarkan waktu terbaru dengan penanganan nilai null yang aman
                chatRooms.sort((a, b) {
                  var dataA = a.data() as Map<String, dynamic>;
                  var dataB = b.data() as Map<String, dynamic>;
                  Timestamp? timeA = dataA['lastTimestamp'] as Timestamp?;
                  Timestamp? timeB = dataB['lastTimestamp'] as Timestamp?;
                  if (timeA == null) return 1;
                  if (timeB == null) return -1;
                  return timeB.compareTo(timeA);
                });

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  itemCount: chatRooms.length,
                  itemBuilder: (context, index) {
                    var roomData = chatRooms[index].data() as Map<String, dynamic>;
                    List<dynamic> users = roomData['users'] ?? [];
                    
                    // Cari ID lawan bicara
                    String otherUserId = users.firstWhere((id) => id != currentUser.uid, orElse: () => '');
                    String lastMessage = roomData['lastMessage'] ?? 'No message';
                    Timestamp? lastTimestamp = roomData['lastTimestamp'] as Timestamp?;

                    return FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
                      builder: (context, userSnapshot) {
                        String title = 'Memuat...';
                        if (userSnapshot.connectionState == ConnectionState.done) {
                          if (userSnapshot.hasData && userSnapshot.data!.exists) {
                            var userData = userSnapshot.data!.data() as Map<String, dynamic>;
                            title = userData['name'] ?? userData['email'] ?? 'Unknown User';
                          } else {
                            title = 'Unknown User';
                          }
                        }

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: _buildChatCard(
                            receiverId: otherUserId, 
                            title: title, 
                            subtitle: lastMessage, 
                            isRecentChat: true, 
                            isDark: isDark,
                            timeText: _formatDateTime(lastTimestamp),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showContactsBottomSheet(context, isDark),
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showContactsBottomSheet(BuildContext context, bool isDark) {
    final User? currentUser = FirebaseService.getCurrentUser();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(width: 40, height: 5, decoration: BoxDecoration(color: isDark ? Colors.grey[700] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('Select Contact', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                  ),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('users').snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                        var rawUsers = snapshot.data?.docs ?? [];
                        var users = rawUsers.where((doc) {
                          var data = doc.data() as Map<String, dynamic>;
                          String documentUid = data.containsKey('uid') ? data['uid'] : doc.id;
                          return documentUid != currentUser?.uid;
                        }).toList();

                        if (users.isEmpty) return Center(child: Text('No contacts found', style: TextStyle(color: isDark ? Colors.white : Colors.black)));

                        return ListView.builder(
                          controller: controller,
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            var doc = users[index];
                            var userData = doc.data() as Map<String, dynamic>;
                            
                            String receiverId = userData.containsKey('uid') ? userData['uid'] : doc.id;
                            String titleName = userData.containsKey('name') ? userData['name'] : 'Unknown User';
                            String subtitleEmail = userData.containsKey('email') ? userData['email'] : 'No email';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: _buildChatCard(receiverId: receiverId, title: titleName, subtitle: subtitleEmail, isRecentChat: false, isDark: isDark),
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

  Widget _buildChatCard({
    required String receiverId, 
    required String title, 
    required String subtitle, 
    required bool isRecentChat, 
    required bool isDark,
    String? timeText,
  }) {
    return GestureDetector(
      onTap: () {
        if (!isRecentChat) Navigator.pop(context);
        Navigator.push(context, MaterialPageRoute(builder: (context) => ChatDetailScreen(receiverId: receiverId, receiverName: title)));
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[850] : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade200),
          boxShadow: isRecentChat ? [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 5, offset: const Offset(0, 2))] : [],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: isDark ? Colors.blue[900] : Colors.blue[100],
              child: Text(
                title.isNotEmpty && title != 'Unknown User' ? title[0].toUpperCase() : '?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.blue[100] : Colors.blue[800]),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 13, 
                      color: isRecentChat ? (isDark ? Colors.grey[300] : Colors.black87) : (isDark ? Colors.grey[500] : Colors.grey[600]),
                      fontWeight: isRecentChat ? FontWeight.w500 : FontWeight.normal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (isRecentChat && timeText != null && timeText.isNotEmpty)
              Text(
                timeText,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.grey[400] : Colors.grey[500],
                ),
              ),
            if (!isRecentChat) Icon(Icons.chevron_right, color: isDark ? Colors.grey[600] : Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}