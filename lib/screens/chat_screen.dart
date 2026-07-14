import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_detail_screen.dart';
import '../firebase/firebase_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All'; 

  final List<String> _filters = ['All', 'Unread', 'Group', 'Direct'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDateTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    DateTime dateTime = timestamp.toDate();
    String hour = dateTime.hour > 12 ? (dateTime.hour - 12).toString() : (dateTime.hour == 0 ? '12' : dateTime.hour.toString());
    String minute = dateTime.minute.toString().padLeft(2, '0');
    String amPm = dateTime.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $amPm';
  }

  Future<void> _togglePinChat(String roomId, bool isCurrentlyPinned) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;
    final docRef = FirebaseFirestore.instance.collection('chat_rooms').doc(roomId);

    if (isCurrentlyPinned) {
      await docRef.update({'pinnedBy': FieldValue.arrayRemove([currentUserId])});
    } else {
      await docRef.update({'pinnedBy': FieldValue.arrayUnion([currentUserId])});
    }
  }

  Future<void> _startDirectChat(String otherUserId, String otherUserName) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    final existingRooms = await FirebaseFirestore.instance
        .collection('chat_rooms')
        .where('isGroup', isEqualTo: false)
        .where('users', arrayContains: currentUserId)
        .get();

    String? targetRoomId;
    for (var doc in existingRooms.docs) {
      List users = doc['users'] ?? [];
      if (users.contains(otherUserId)) {
        targetRoomId = doc.id;
        break;
      }
    }

    if (targetRoomId == null) {
      final newRoomDoc = await FirebaseFirestore.instance.collection('chat_rooms').add({
        'users': [currentUserId, otherUserId],
        'isGroup': false,
        'lastMessage': 'Chat room created',
        'lastTimestamp': FieldValue.serverTimestamp(),
        'pinnedBy': [],
        'unreadCounts': {currentUserId: 0, otherUserId: 0},
      });
      targetRoomId = newRoomDoc.id;
    }

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ChatDetailScreen(
          chatRoomId: targetRoomId!, 
          targetName: otherUserName, 
          isGroup: false, 
          targetUserId: otherUserId
        )),
      );
    }
  }

  Future<void> _createNewGroup(String groupName, List<String> selectedUserIds) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    List<String> allParticipants = [currentUserId, ...selectedUserIds];
    Map<String, int> initialUnread = { for (var id in allParticipants) id : 0 };

    final newGroupDoc = await FirebaseFirestore.instance.collection('chat_rooms').add({
      'users': allParticipants,
      'isGroup': true,
      'groupName': groupName,
      'lastMessage': 'Group chat created',
      'lastTimestamp': FieldValue.serverTimestamp(),
      'createdBy': currentUserId,
      'pinnedBy': [],
      'unreadCounts': initialUnread,
    });

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ChatDetailScreen(
          chatRoomId: newGroupDoc.id, 
          targetName: groupName, 
          isGroup: true
        )),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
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
              child: Text('Messages', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textColor, letterSpacing: -0.5)),
            ),
            const SizedBox(height: 8),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Row(
                children: [
                  Expanded(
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
                        onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
                        style: TextStyle(color: textColor, fontSize: 15),
                        decoration: InputDecoration(
                          hintText: 'Search conversations...',
                          hintStyle: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[400]),
                          prefixIcon: Padding(padding: const EdgeInsets.only(left: 8.0), child: Icon(Icons.search, color: isDark ? Colors.grey[500] : const Color(0xFF8C93A1), size: 22)),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    height: 50, width: 50,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [if (!isDark) BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                      border: Border.all(color: isDark ? Colors.grey[800]! : Colors.transparent),
                    ),
                    child: IconButton(icon: Icon(Icons.tune_rounded, color: isDark ? Colors.grey[300] : const Color(0xFF1A62E8), size: 22), onPressed: () {}),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: _filters.map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10.0),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedFilter = filter),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF1A62E8) : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
                          borderRadius: BorderRadius.circular(24), 
                          border: Border.all(color: isSelected ? Colors.transparent : (isDark ? Colors.grey[800]! : Colors.grey.shade300)),
                          boxShadow: [if (isSelected && !isDark) BoxShadow(color: const Color(0xFF1A62E8).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
                        ),
                        child: Text(filter, style: TextStyle(fontSize: 14, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500, color: isSelected ? Colors.white : (isDark ? Colors.grey[400] : Colors.grey[600]))),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: currentUser == null
                  ? _buildEmptyState(isDark, message: 'Please login first.')
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('chat_rooms').where('users', arrayContains: currentUser.uid).snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return _buildEmptyState(isDark);

                        var rawRooms = snapshot.data!.docs.where((doc) {
                          var data = doc.data() as Map<String, dynamic>;
                          bool isGroup = data['isGroup'] ?? false;
                          int unreadCount = (data['unreadCounts'] ?? {})[currentUser.uid] ?? 0;
                          
                          if (_selectedFilter == 'Group' && !isGroup) return false;
                          if (_selectedFilter == 'Direct' && isGroup) return false;
                          if (_selectedFilter == 'Unread' && unreadCount == 0) return false;
                          
                          String roomName = isGroup ? (data['groupName'] ?? '') : '';
                          if (_searchQuery.isNotEmpty && !roomName.toLowerCase().contains(_searchQuery) && isGroup) return false;
                          return true;
                        }).toList();

                        rawRooms.sort((a, b) {
                          Timestamp? timeA = (a.data() as Map<String, dynamic>)['lastTimestamp'] as Timestamp?;
                          Timestamp? timeB = (b.data() as Map<String, dynamic>)['lastTimestamp'] as Timestamp?;
                          if (timeA == null) return 1;
                          if (timeB == null) return -1;
                          return timeB.compareTo(timeA);
                        });

                        List<QueryDocumentSnapshot> pinnedRooms = [];
                        List<QueryDocumentSnapshot> recentRooms = [];

                        for (var room in rawRooms) {
                          if (((room.data() as Map<String, dynamic>)['pinnedBy'] ?? []).contains(currentUser.uid)) {
                            pinnedRooms.add(room);
                          } else {
                            recentRooms.add(room);
                          }
                        }

                        if (pinnedRooms.isEmpty && recentRooms.isEmpty) return _buildEmptyState(isDark);

                        return ListView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 80), 
                          children: [
                            if (pinnedRooms.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                                child: Text('PINNED', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isDark ? Colors.grey[500] : Colors.grey[400], letterSpacing: 1.2)),
                              ),
                              ...pinnedRooms.map((doc) => _buildChatRowFromDoc(context, doc, currentUser.uid, isDark, isPinned: true)),
                            ],
                            if (recentRooms.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                                child: Text('ALL MESSAGES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isDark ? Colors.grey[500] : Colors.grey[400], letterSpacing: 1.2)),
                              ),
                              ...recentRooms.map((doc) => _buildChatRowFromDoc(context, doc, currentUser.uid, isDark, isPinned: false)),
                            ]
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddMenuBottomSheet(context, isDark),
        backgroundColor: const Color(0xFF1A62E8),
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.edit_square, color: Colors.white, size: 22),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, {String message = 'No active conversations found'}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: isDark ? Colors.grey[850] : Colors.blue.withOpacity(0.05), shape: BoxShape.circle),
            child: Icon(Icons.chat_bubble_outline_rounded, size: 48, color: isDark ? Colors.grey[600] : const Color(0xFF1A62E8).withOpacity(0.5)),
          ),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 15, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildChatRowFromDoc(BuildContext context, QueryDocumentSnapshot doc, String currentUserId, bool isDark, {required bool isPinned}) {
    var data = doc.data() as Map<String, dynamic>;
    bool isGroup = data['isGroup'] ?? false;
    
    // Ambil Data dari Firestore
    String rawLastMessage = data['lastMessage'] ?? '';
    String lastSenderId = data['lastSenderId'] ?? '';
    String lastSenderName = data['lastSenderName'] ?? '';
    String timeText = _formatDateTime(data['lastTimestamp'] as Timestamp?);
    int unreadCount = (data['unreadCounts'] ?? {})[currentUserId] ?? 0;

    // ====================================================================
    // LOGIKA UI: TAMPILKAN "You:", "Nama:", ATAU POTONG JIKA KEPANJANGAN
    // ====================================================================
    String displaySubtitle = rawLastMessage;
    
    if (rawLastMessage.isNotEmpty) {
      if (lastSenderId == currentUserId) {
        displaySubtitle = 'You: $rawLastMessage';
      } else if (isGroup && lastSenderName.isNotEmpty) {
        displaySubtitle = '$lastSenderName: $rawLastMessage';
      }
    }

    // POTONG TEKS JIKA LEBIH DARI 30 KARAKTER (Bisa diubah angkanya)
    if (displaySubtitle.length > 30) {
      displaySubtitle = '${displaySubtitle.substring(0, 30)} . . .';
    }
    // ====================================================================

    if (isGroup) {
      return _AnimatedListItem(
        index: 0,
        child: _renderItemRow(
          context: context, roomId: doc.id, isGroup: true, title: data['groupName'] ?? 'Group Chat',
          subtitle: displaySubtitle, timeText: timeText, unreadCount: unreadCount, isPinned: isPinned, isDark: isDark,
        ),
      );
    } else {
      String otherUserId = (data['users'] ?? []).firstWhere((id) => id != currentUserId, orElse: () => '');
      return FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
        builder: (context, userSnapshot) {
          String title = '...';
          if (userSnapshot.connectionState == ConnectionState.done && userSnapshot.hasData && userSnapshot.data!.exists) {
            var userData = userSnapshot.data!.data() as Map<String, dynamic>;
            title = userData['name'] ?? userData['email'] ?? 'User';
          }
          return _AnimatedListItem(
            index: 0,
            child: _renderItemRow(
              context: context, roomId: doc.id, isGroup: false, customTargetId: otherUserId, title: title,
              subtitle: displaySubtitle, timeText: timeText, unreadCount: unreadCount, isPinned: isPinned, isDark: isDark,
            ),
          );
        },
      );
    }
  }

  Widget _renderItemRow({
    required BuildContext context, required String roomId, required bool isGroup, String? customTargetId,
    required String title, required String subtitle, required String timeText,
    required int unreadCount, required bool isPinned, required bool isDark,
  }) {
    final bool hasUnread = unreadCount > 0;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context, 
          MaterialPageRoute(builder: (context) => ChatDetailScreen(
            chatRoomId: roomId, 
            targetName: title, 
            isGroup: isGroup, 
            targetUserId: customTargetId
          ))
        );
      },
      onLongPress: () => _showPinOptionsDialog(context, roomId, isPinned),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: isPinned ? (isDark ? const Color(0xFF1E2436) : const Color(0xFFF0F5FF)) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 54, height: 54,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark ? [Colors.blue.shade900, Colors.blue.shade800] : [const Color(0xFFE2EAFC), const Color(0xFFD1E0FF)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  title.isNotEmpty ? title[0].toUpperCase() : '?',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A62E8)),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title, style: TextStyle(fontSize: 16, fontWeight: hasUnread ? FontWeight.bold : FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1A1A1A)), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (isPinned) 
                        Padding(padding: const EdgeInsets.only(left: 6.0), child: Icon(Icons.push_pin_rounded, size: 14, color: isDark ? Colors.grey[500] : const Color(0xFF1A62E8))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(subtitle.isNotEmpty ? subtitle : 'No messages yet', style: TextStyle(fontSize: 13.5, color: hasUnread ? (isDark ? Colors.grey[200] : Colors.black87) : (isDark ? Colors.grey[400] : Colors.grey[500]), fontWeight: hasUnread ? FontWeight.w600 : FontWeight.normal), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(timeText.isNotEmpty ? timeText : "", style: TextStyle(fontSize: 11.5, fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w500, color: hasUnread ? const Color(0xFF1A62E8) : (isDark ? Colors.grey[500] : Colors.grey[400]))),
                const SizedBox(height: 8),
                if (hasUnread)
                  Container(
                    constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFFE83A3A), borderRadius: BorderRadius.circular(11)),
                    child: Center(child: Text(unreadCount > 99 ? '99+' : unreadCount.toString(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
                  )
                else
                  const SizedBox(height: 22),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // (Sisa kode Modal/Dialog _showPinOptionsDialog, _showAddMenuBottomSheet, dll tetap sama)
  void _showPinOptionsDialog(BuildContext context, String roomId, bool isPinned) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E1E1E) : Colors.white,
        title: Text(isPinned ? 'Unpin Chat?' : 'Pin Chat?', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          isPinned ? 'This conversation will be moved back to the recent messages list.' : 'This conversation will stay at the top of your messages list.',
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _togglePinChat(roomId, isPinned);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A62E8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
            child: Text(isPinned ? 'Unpin' : 'Pin', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAddMenuBottomSheet(BuildContext context, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 40, height: 5, decoration: BoxDecoration(color: isDark ? Colors.grey[700] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFF1A62E8).withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF1A62E8))),
                title: Text('New Direct Chat', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                subtitle: Text('Start messaging with a contact', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 13)),
                onTap: () { Navigator.pop(context); _showContactsBottomSheet(context, isDark, isGroupSelection: false); },
              ),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Divider()),
              ListTile(
                leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: const Color(0xFF00A884).withOpacity(0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.group_add_rounded, color: Color(0xFF00A884))),
                title: Text('Create Group Chat', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                subtitle: Text('Chat with multiple members', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 13)),
                onTap: () { Navigator.pop(context); _showContactsBottomSheet(context, isDark, isGroupSelection: true); },
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  void _showContactsBottomSheet(BuildContext context, bool isDark, {required bool isGroupSelection}) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    List<String> selectedMembers = [];

    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.8, minChildSize: 0.5, maxChildSize: 0.95,
              builder: (_, controller) {
                return Container(
                  decoration: BoxDecoration(color: isDark ? const Color(0xFF121212) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(width: 40, height: 5, decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                      Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(isGroupSelection ? 'Select Members' : 'Select Contact', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                            if (isGroupSelection && selectedMembers.isNotEmpty)
                              ElevatedButton(
                                onPressed: () { Navigator.pop(context); _showGroupNameDialog(context, isDark, selectedMembers); },
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A62E8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), elevation: 0),
                                child: const Text('Next', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              )
                          ],
                        ),
                      ),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('users').snapshots(),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Color(0xFF1A62E8)));
                            var users = (snapshot.data?.docs ?? []).where((doc) => doc.id != currentUser?.uid).toList();
                            if (users.isEmpty) return Center(child: Text('No contacts found', style: TextStyle(color: isDark ? Colors.grey[500] : Colors.grey[600])));

                            return ListView.builder(
                              controller: controller, itemCount: users.length,
                              itemBuilder: (context, index) {
                                var userData = users[index].data() as Map<String, dynamic>;
                                String uid = users[index].id;
                                String name = userData['name'] ?? userData['email'] ?? 'Unknown';
                                bool isChecked = selectedMembers.contains(uid);

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                                  leading: Container(
                                    width: 48, height: 48,
                                    decoration: BoxDecoration(color: isDark ? Colors.grey[800] : const Color(0xFFF0F5FF), borderRadius: BorderRadius.circular(14)),
                                    child: Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A62E8)))),
                                  ),
                                  title: Text(name, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                                  subtitle: Text(userData['email'] ?? '', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[500] : Colors.grey[600])),
                                  trailing: isGroupSelection
                                      ? Checkbox(
                                          value: isChecked, activeColor: const Color(0xFF1A62E8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                          onChanged: (val) { setSheetState(() { if (val == true) { selectedMembers.add(uid); } else { selectedMembers.remove(uid); } }); },
                                        )
                                      : Icon(Icons.chevron_right_rounded, color: isDark ? Colors.grey[600] : Colors.grey[400]),
                                  onTap: () {
                                    if (isGroupSelection) {
                                      setSheetState(() { if (isChecked) { selectedMembers.remove(uid); } else { selectedMembers.add(uid); } });
                                    } else {
                                      Navigator.pop(context);
                                      _startDirectChat(uid, name);
                                    }
                                  },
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
          }
        );
      },
    );
  }

  void _showGroupNameDialog(BuildContext context, bool isDark, List<String> selectedMembers) {
    final TextEditingController groupNameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          title: Text('Group Name', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: isDark ? Colors.white : Colors.black)),
          content: TextField(
            controller: groupNameController, autofocus: true, style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              hintText: 'e.g. Night Shift Nurses', hintStyle: TextStyle(color: isDark ? Colors.grey[600] : Colors.grey[400]),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: isDark ? Colors.grey[700]! : Colors.grey.shade300)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1A62E8))),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
            ElevatedButton(
              onPressed: () {
                if (groupNameController.text.trim().isNotEmpty) {
                  Navigator.pop(context);
                  _createNewGroup(groupNameController.text.trim(), selectedMembers);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A62E8), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
              child: const Text('Create', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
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
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) { return FadeTransition(opacity: _fadeAnimation, child: SlideTransition(position: _slideAnimation, child: widget.child)); }
}