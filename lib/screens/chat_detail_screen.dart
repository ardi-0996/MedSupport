import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../firebase/firebase_service.dart';
import '../firebase/notification_service.dart'; // 🔥 PERBAIKAN: Import NotificationService

class ChatDetailScreen extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const ChatDetailScreen({
    super.key,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _markMessagesAsRead();
  }

  // Fungsi untuk menandai pesan dibaca
  void _markMessagesAsRead() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    String chatRoomId = FirebaseService.getChatRoomId(currentUser.uid, widget.receiverId);

    var querySnapshot = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUser.uid)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in querySnapshot.docs) {
      await doc.reference.update({'isRead': true});
    }
  }

  // Fungsi pembantu untuk memformat waktu pesan (HH:mm)
  String _formatDateTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    DateTime dateTime = timestamp.toDate();
    String hour = dateTime.hour.toString().padLeft(2, '0');
    String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // Fungsi pengiriman dengan penanganan error
  void _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    try {
      String messageToSend = _messageController.text.trim();
      _messageController.clear(); 

      // 1. Simpan pesan ke Firestore
      await FirebaseService.sendMessage(
        widget.receiverId,
        messageToSend,
      );
      
      _markMessagesAsRead(); 

      // 🔥 2. PERBAIKAN: Panggil fungsi Notifikasi ke HP Lawan!
      final currentUser = _auth.currentUser;
      String myName = currentUser?.displayName ?? currentUser?.email?.split('@')[0] ?? 'Nurse';
      
      await NotificationService.sendPushNotification(
        widget.receiverId, 
        myName, 
        messageToSend
      );

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim pesan: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String chatRoomId = currentUser != null 
        ? FirebaseService.getChatRoomId(currentUser.uid, widget.receiverId) 
        : '';

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        title: Text(widget.receiverName, style: TextStyle(color: isDark ? Colors.white : Colors.black)),
        iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.black),
        elevation: 1,
      ),
      body: Column(
        children: [
          Expanded(
            child: chatRoomId.isEmpty
                ? const Center(child: Text('User tidak terautentikasi'))
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('chat_rooms')
                        .doc(chatRoomId)
                        .collection('messages')
                        .orderBy('timestamp', descending: true)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Center(child: Text('Belum ada pesan. Mulai obrolan!'));
                      }

                      var messages = snapshot.data!.docs;

                      return ListView.builder(
                        reverse: true, 
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          var data = messages[index].data() as Map<String, dynamic>;
                          bool isMe = data['senderId'] == currentUser?.uid;
                          Timestamp? timestamp = data['timestamp'] as Timestamp?;

                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                // Balon Pesan
                                Container(
                                  margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 14),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isMe ? Colors.blue[400] : (isDark ? Colors.grey[800] : Colors.grey[300]),
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(16),
                                      topRight: const Radius.circular(16),
                                      bottomLeft: Radius.circular(isMe ? 16 : 0),
                                      bottomRight: Radius.circular(isMe ? 0 : 16),
                                    ),
                                  ),
                                  child: Text(
                                    data['message'] ?? '',
                                    style: TextStyle(
                                      color: isMe ? Colors.white : (isDark ? Colors.white : Colors.black87),
                                    ),
                                  ),
                                ),
                                // Teks Jam di bawah pesan
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                                  child: Text(
                                    _formatDateTime(timestamp),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isDark ? Colors.grey[500] : Colors.grey[600],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: isDark ? Colors.grey[850] : Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black),
                    decoration: InputDecoration(
                      hintText: 'Ketik pesan...',
                      hintStyle: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
                      filled: true,
                      fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: Colors.blue,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 18),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}