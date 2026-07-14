import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🔥 IMPORT BARU DITAMBAHKAN
import '../firebase/notification_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final String chatRoomId;
  final String targetName;
  final bool isGroup;
  final String? targetUserId;

  const ChatDetailScreen({
    super.key,
    required this.chatRoomId,
    required this.targetName,
    required this.isGroup,
    this.targetUserId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  bool _isUploading = false; 

  @override
  void initState() {
    super.initState();
    _markMessagesAsRead();
  }

  void _markMessagesAsRead() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    await FirebaseFirestore.instance.collection('chat_rooms').doc(widget.chatRoomId).set({
      'unreadCounts': {
        currentUser.uid: 0
      }
    }, SetOptions(merge: true));

    var querySnapshot = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .doc(widget.chatRoomId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUser.uid)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in querySnapshot.docs) {
      await doc.reference.update({'isRead': true});
    }
  }

  String _formatDateTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    DateTime dateTime = timestamp.toDate();
    String hour = dateTime.hour > 12 ? (dateTime.hour - 12).toString() : (dateTime.hour == 0 ? '12' : dateTime.hour.toString());
    String minute = dateTime.minute.toString().padLeft(2, '0');
    String amPm = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $amPm';
  }

  Future<String?> _convertFileToBase64(File file) async {
    try {
      int fileSizeInBytes = await file.length();
      if (fileSizeInBytes > 700000) { 
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('File terlalu besar! Maksimal 700 KB.')));
        return null;
      }
      final bytes = await file.readAsBytes();
      return base64Encode(bytes); 
    } catch (e) {
      debugPrint('Convert error: $e');
      return null;
    }
  }

  void _sendMessage({String? customText, String? type, String? base64Data, String? fileName}) async {
    final text = customText ?? _messageController.text.trim();
    if (text.isEmpty && base64Data == null) return;

    if (customText == null) _messageController.clear();

    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return;

      DocumentSnapshot roomDoc = await FirebaseFirestore.instance.collection('chat_rooms').doc(widget.chatRoomId).get();
      Map<String, dynamic> roomData = roomDoc.data() as Map<String, dynamic>? ?? {};
      Map<String, dynamic> unreadCounts = roomData['unreadCounts'] ?? {};
      List<dynamic> users = roomData['users'] ?? [];

      for (String userId in users) {
        if (userId != currentUser.uid) {
          unreadCounts[userId] = (unreadCounts[userId] ?? 0) + 1;
        }
      }
      
      await FirebaseFirestore.instance
          .collection('chat_rooms')
          .doc(widget.chatRoomId)
          .collection('messages')
          .add({
        'senderId': currentUser.uid,
        'receiverId': widget.isGroup ? 'GROUP' : widget.targetUserId,
        'message': text,
        'type': type ?? 'text',
        'fileUrl': base64Data, 
        'fileName': fileName,
        'timestamp': FieldValue.serverTimestamp(),
        'isRead': false,
      });

      String myName = currentUser.displayName ?? currentUser.email?.split('@')[0] ?? 'User';
      String rawMessage = type == 'image' ? '📷 Photo' : (type == 'file' ? '📁 File: $fileName' : text);

      await FirebaseFirestore.instance.collection('chat_rooms').doc(widget.chatRoomId).set({
        'lastMessage': rawMessage,            
        'lastSenderId': currentUser.uid,      
        'lastSenderName': myName,             
        'lastTimestamp': FieldValue.serverTimestamp(),
        'unreadCounts': unreadCounts,
      }, SetOptions(merge: true));

      // ============== UPDATE: LOGIKA PENGECEKAN NOTIFIKASI ==============
      if (!widget.isGroup && widget.targetUserId != null) {
        // Ambil data pengaturan yang disimpan di memori HP
        final prefs = await SharedPreferences.getInstance();
        bool isAllNotifOn = prefs.getBool('all_notifications') ?? true;
        bool isChatNotifOn = prefs.getBool('chat_alerts') ?? true;

        // Hanya kirim notifikasi JIKA kedua setting menyala
        if (isAllNotifOn && isChatNotifOn) {
          await NotificationService.sendPushNotification(
            widget.targetUserId!, 
            myName, 
            type == 'image' ? 'Sent a photo' : (type == 'file' ? 'Sent a file' : text)
          );
        }
      }
      // ===================================================================

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to send: $e')));
    }
  }

  Future<void> _pickAndSendMedia(String mode) async {
    setState(() => _isUploading = true);

    try {
      if (mode == 'camera' || mode == 'gallery') {
        final picker = ImagePicker();
        final source = mode == 'camera' ? ImageSource.camera : ImageSource.gallery;
        final pickedFile = await picker.pickImage(source: source, imageQuality: 30); 
        
        if (pickedFile != null) {
          File file = File(pickedFile.path);
          String? base64String = await _convertFileToBase64(file);
          
          if (base64String != null) {
            _sendMessage(customText: '📷 Photo', type: 'image', base64Data: base64String, fileName: pickedFile.name);
          }
        }
      } else if (mode == 'file') {
        final result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
        );
        
        if (result != null && result.files.single.path != null) {
          File file = File(result.files.single.path!);
          String fileName = result.files.single.name;
          String? base64String = await _convertFileToBase64(file);
          
          if (base64String != null) {
            _sendMessage(customText: '📁 File: $fileName', type: 'file', base64Data: base64String, fileName: fileName);
          }
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error selecting media: $e')));
    } finally {
      setState(() => _isUploading = false);
    }
  }

  void _showAttachmentMenu(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(color: isDark ? Colors.grey[900] : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(20))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 5, decoration: BoxDecoration(color: isDark ? Colors.grey[700] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 16),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFEAFCEF), child: Icon(Icons.camera_alt, color: Colors.green)),
              title: const Text('Take Photo (Camera)', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () { Navigator.pop(context); _pickAndSendMedia('camera'); },
            ),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFE3EDFF), child: Icon(Icons.image, color: Color(0xFF1A62E8))),
              title: const Text('Send Image (Gallery)', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () { Navigator.pop(context); _pickAndSendMedia('gallery'); },
            ),
            ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFFFF3E0), child: Icon(Icons.insert_drive_file, color: Colors.orange)),
              title: const Text('Send Document / File', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () { Navigator.pop(context); _pickAndSendMedia('file'); },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showGroupMembers(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, 
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF121212) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 5, decoration: BoxDecoration(color: isDark ? Colors.grey[700] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 16),
              Text('Group Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('chat_rooms').doc(widget.chatRoomId).snapshots(),
                  builder: (context, roomSnapshot) {
                    if (roomSnapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
                    
                    var roomData = roomSnapshot.data?.data() as Map<String, dynamic>?;
                    List<dynamic> userIds = roomData?['users'] ?? [];

                    return ListView.builder(
                      controller: controller,
                      itemCount: userIds.length,
                      physics: const BouncingScrollPhysics(),
                      itemBuilder: (context, index) {
                        String userId = userIds[index];
                        
                        return FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
                          builder: (context, userSnapshot) {
                            if (!userSnapshot.hasData) return const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
                            if (!userSnapshot.data!.exists) return const SizedBox.shrink();
                            
                            var userData = userSnapshot.data!.data() as Map<String, dynamic>;
                            String name = userData['name'] ?? userData['email'] ?? 'Unknown User';
                            String email = userData['email'] ?? '';
                            bool isOnline = userData['isOnline'] ?? false;
                            bool isMe = userId == _auth.currentUser?.uid;
                            
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                              leading: Stack(
                                children: [
                                  Container(
                                    width: 46, height: 46,
                                    decoration: BoxDecoration(color: isDark ? Colors.grey[800] : const Color(0xFFF0F5FF), borderRadius: BorderRadius.circular(14)),
                                    child: Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A62E8)))),
                                  ),
                                  if (!isMe)
                                    Positioned(
                                      right: 0, bottom: 0,
                                      child: Container(
                                        width: 12, height: 12,
                                        decoration: BoxDecoration(
                                          color: isOnline ? Colors.green : Colors.grey,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: isDark ? const Color(0xFF121212) : Colors.white, width: 2)
                                        ),
                                      ),
                                    )
                                ],
                              ),
                              title: Row(
                                children: [
                                  Flexible(child: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87), overflow: TextOverflow.ellipsis)),
                                  if (isMe) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(color: const Color(0xFF1A62E8).withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                                      child: const Text('You', style: TextStyle(fontSize: 10, color: Color(0xFF1A62E8), fontWeight: FontWeight.bold)),
                                    )
                                  ]
                                ]
                              ),
                              subtitle: Text(email, style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[500] : Colors.grey[600])),
                            );
                          }
                        );
                      }
                    );
                  }
                )
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color actionIconColor = isDark ? Colors.grey[300]! : Colors.black87;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[950] : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: isDark ? Colors.grey[800] : Colors.grey.shade100, height: 1),
        ),
        leadingWidth: 44,
        leading: IconButton(
          padding: EdgeInsets.zero,
          icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white : Colors.black, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: GestureDetector(
          onTap: widget.isGroup ? () => _showGroupMembers(context, isDark) : null,
          behavior: HitTestBehavior.opaque,
          child: Row(
            children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(color: const Color(0xFFE2EAFC), borderRadius: BorderRadius.circular(12)),
                child: Center(
                  child: Text(
                    widget.targetName.isNotEmpty ? widget.targetName[0].toUpperCase() : '?',
                    style: const TextStyle(color: Color(0xFF1A62E8), fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.targetName,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 16, fontWeight: FontWeight.bold),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    if (widget.isGroup)
                      Row(
                        children: [
                          Text('Group Chat', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 12, fontWeight: FontWeight.w500)),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, size: 14, color: isDark ? Colors.grey[400] : Colors.grey[600]), 
                        ],
                      )
                    else if (widget.targetUserId != null)
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance.collection('users').doc(widget.targetUserId).snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) return Text('Updating...', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 12));
                          if (!snapshot.hasData || !snapshot.data!.exists) return Text('Offline', style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey, fontSize: 12));
                          
                          var userData = snapshot.data!.data() as Map<String, dynamic>?;
                          bool isOnline = userData?['isOnline'] ?? false; 
                          
                          return Text(
                            isOnline ? 'Online' : 'Offline',
                            style: TextStyle(
                              color: isOnline ? (isDark ? Colors.green[400] : Colors.green[600]) : (isDark ? Colors.grey[500] : Colors.grey), 
                              fontSize: 12, fontWeight: FontWeight.w500
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.videocam_outlined, color: actionIconColor, size: 24),
                Icon(Icons.arrow_drop_down, color: actionIconColor, size: 18),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Container(height: 24, width: 1, color: isDark ? Colors.grey[700] : Colors.grey.shade300),
          const SizedBox(width: 4),
          IconButton(icon: Icon(Icons.search, color: actionIconColor, size: 22), onPressed: () {}),
          IconButton(icon: Icon(Icons.more_vert, color: actionIconColor, size: 22), onPressed: () {}),
          const SizedBox(width: 4),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chat_rooms')
                  .doc(widget.chatRoomId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text('Say hi to start the conversation!'));

                var messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    var data = messages[index].data() as Map<String, dynamic>;
                    bool isMe = data['senderId'] == currentUser?.uid;
                    Timestamp? timestamp = data['timestamp'] as Timestamp?;
                    String type = data['type'] ?? 'text';
                    String? fileData = data['fileUrl']; 

                    return Column(
                      children: [
                        if (index == messages.length - 1) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            decoration: BoxDecoration(color: isDark ? Colors.grey[850] : const Color(0xFFF5F6F8), borderRadius: BorderRadius.circular(14), border: Border.all(color: isDark ? Colors.grey[800]! : Colors.grey.shade100)),
                            child: Text('Today', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                          ),
                          const SizedBox(height: 24),
                        ],

                        _AnimatedListItem(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: Row(
                              mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!isMe && !widget.isGroup) ...[
                                  CircleAvatar(
                                    radius: 18, backgroundColor: const Color(0xFFFCE4EC),
                                    child: Text(widget.targetName.isNotEmpty ? widget.targetName[0].toUpperCase() : 'P', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.pink)),
                                  ),
                                  const SizedBox(width: 8),
                                ],

                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.only(left: 14, right: 14, top: 12, bottom: 6),
                                    decoration: BoxDecoration(
                                      color: isMe ? (isDark ? const Color(0xFF1E2746) : const Color(0xFFE3EDFF)) : (isDark ? Colors.grey[900] : const Color(0xFFF8F9FA)),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: isMe ? Colors.transparent : (isDark ? Colors.grey[800]! : Colors.grey.shade200)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (type == 'image' && fileData != null) 
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(10),
                                            child: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxWidth: 220, 
                                                maxHeight: 300, 
                                              ),
                                              child: Image.memory(
                                                base64Decode(fileData), 
                                                fit: BoxFit.contain, 
                                                errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image, size: 50, color: Colors.grey),
                                              ),
                                            ),
                                          )
                                        else if (type == 'file')
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.insert_drive_file, color: Colors.orange, size: 28),
                                              const SizedBox(width: 8),
                                              Flexible(child: Text(data['fileName'] ?? 'Document.file', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87), overflow: TextOverflow.ellipsis)),
                                            ],
                                          )
                                        else
                                          Text(data['message'] ?? '', style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 14.5, height: 1.35)),
                                        
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const SizedBox(width: 60), 
                                            Text(_formatDateTime(timestamp), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isDark ? Colors.grey[400] : Colors.black)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          if (_isUploading) const LinearProgressIndicator(color: Color(0xFF1A62E8)),

          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(color: isDark ? Colors.grey[900] : Colors.white, border: Border(top: BorderSide(color: isDark ? Colors.grey[850]! : Colors.grey.shade100))),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(color: isDark ? Colors.grey[850] : Colors.white, borderRadius: BorderRadius.circular(24), border: Border.all(color: isDark ? Colors.grey[700]! : Colors.grey.shade200)),
                      child: Row(
                        children: [
                          const SizedBox(width: 6),
                          IconButton(icon: Icon(Icons.attach_file, color: isDark ? Colors.grey[400] : Colors.grey[500], size: 20), onPressed: _isUploading ? null : () => _showAttachmentMenu(context, isDark)),
                          Expanded(
                            child: TextField(
                              controller: _messageController, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontSize: 14),
                              decoration: InputDecoration(hintText: 'Type a message...', hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: _isUploading ? null : () => _sendMessage(),
                    child: Container(
                      width: 46, height: 46,
                      decoration: BoxDecoration(color: _isUploading ? Colors.grey : const Color(0xFF1A62E8), shape: BoxShape.circle),
                      child: const Center(child: Icon(Icons.send, color: Colors.white, size: 20)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) { return FadeTransition(opacity: _fadeAnimation, child: SlideTransition(position: _slideAnimation, child: widget.child)); }
}