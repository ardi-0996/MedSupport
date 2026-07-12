import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseService {
  static final FirebaseAuth auth = FirebaseAuth.instance;
  static final FirebaseFirestore firestore = FirebaseFirestore.instance;
  static final GoogleSignIn googleSignIn = GoogleSignIn();

  // ==================== SAVE USER TO FIRESTORE ====================
  // Fungsi untuk otomatis menyimpan data user ke database agar muncul di kontak
  static Future<void> saveUserToFirestore(User user) async {
    final doc = await firestore.collection('users').doc(user.uid).get();
    if (!doc.exists) {
      await firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email,
        'name': user.displayName ?? user.email!.split('@')[0],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // ==================== LOGIN EMAIL ====================
  static Future<User?> login(String email, String password) async {
    try {
      UserCredential result = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (result.user != null) {
        await saveUserToFirestore(result.user!); // Simpan saat login sukses
      }
      return result.user;
    } catch (e) {
      print('Login error: $e');
      return null;
    }
  }

  // ==================== LOGIN GOOGLE ====================
  static Future<User?> loginWithGoogle() async {
    try {
      await googleSignIn.signOut();
      GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;

      GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential result = await auth.signInWithCredential(credential);
      if (result.user != null) {
        await saveUserToFirestore(result.user!); // Simpan saat login sukses
      }
      return result.user;
    } catch (e) {
      print('Google login error: $e');
      return null;
    }
  }

  // ==================== REGISTER ====================
  static Future<User?> register(String email, String password) async {
    try {
      UserCredential result = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (result.user != null) {
        await saveUserToFirestore(result.user!); // Simpan saat register sukses
      }
      return result.user;
    } catch (e) {
      print('Register error: $e');
      return null;
    }
  }

  // ==================== LOGOUT ====================
  static Future<void> logout() async {
    await googleSignIn.signOut();
    await auth.signOut();
  }

  // ==================== RESET PASSWORD ====================
  static Future<void> resetPassword(String email) async {
    await auth.sendPasswordResetEmail(email: email);
  }

  // ==================== GET CURRENT USER ====================
  static User? getCurrentUser() {
    return auth.currentUser;
  }

  // ==================== CHECK LOGIN STATUS ====================
  static Stream<User?> get authStateChanges {
    return auth.authStateChanges();
  }

  // ==================== CHAT SERVICES ====================
  // Membuat ID Room unik gabungan dari 2 User ID agar room tidak tertukar
  static String getChatRoomId(String userId1, String userId2) {
    List<String> ids = [userId1, userId2];
    ids.sort(); 
    return ids.join('_');
  }

  // Fungsi Kirim Pesan ke Firestore
  static Future<void> sendMessage(String receiverId, String message) async {
    final String currentUserId = auth.currentUser!.uid;
    final String currentEmail = auth.currentUser!.email!;
    final Timestamp timestamp = Timestamp.now();

    Map<String, dynamic> newMessage = {
      'senderId': currentUserId,
      'senderEmail': currentEmail,
      'receiverId': receiverId,
      'message': message,
      'timestamp': timestamp,
    };

    String chatRoomId = getChatRoomId(currentUserId, receiverId);

    await firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .add(newMessage);
  }

  // Fungsi Mengambil Pesan secara Real-time Stream
  static Stream<QuerySnapshot> getMessages(String userId, String otherUserId) {
    String chatRoomId = getChatRoomId(userId, otherUserId);

    return firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots();
  }
}