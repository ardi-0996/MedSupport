import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirebaseService {
  static final FirebaseAuth auth = FirebaseAuth.instance;
  static final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // --- FUNGSI AUTHENTICATION & USER MANAGEMENT ---
  static Stream<User?> get authStateChanges => auth.authStateChanges();

  static User? getCurrentUser() {
    return auth.currentUser;
  }

  static Future<User?> login(String email, String password) async {
    try {
      UserCredential userCredential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } catch (e) {
      return null;
    }
  }

  static Future<User?> loginWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await auth.signInWithCredential(credential);
      return userCredential.user;
    } catch (e) {
      return null;
    }
  }

  static Future<void> logout() async {
    await auth.signOut();
    await GoogleSignIn().signOut();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('isLoggedIn');
    await prefs.remove('userId');
    await prefs.remove('userEmail');
    await prefs.remove('userName');
    await prefs.remove('userPhoto');
  }

  static Future<void> resetPassword(String email) async {
    await auth.sendPasswordResetEmail(email: email);
  }

  // --- FUNGSI PROSES CHAT ---
  static String getChatRoomId(String userId1, String userId2) {
    List<String> ids = [userId1, userId2];
    ids.sort();
    return ids.join("_");
  }

  static Future<void> sendMessage(String receiverId, String message) async {
    final User? currentUser = auth.currentUser;
    if (currentUser == null) throw Exception("User tidak login");

    final Timestamp timestamp = Timestamp.now(); 

    Map<String, dynamic> newMessage = {
      'senderId': currentUser.uid,
      'receiverId': receiverId,
      'message': message,
      'timestamp': timestamp,
      'isRead': false,
    };

    String chatRoomId = getChatRoomId(currentUser.uid, receiverId);

    await firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .collection('messages')
        .add(newMessage);
        
    await firestore
        .collection('chat_rooms')
        .doc(chatRoomId)
        .set({
      'users': [currentUser.uid, receiverId],
      'lastMessage': message,
      'lastTimestamp': timestamp,
    }, SetOptions(merge: true));
  }

  // --- FUNGSI PUSH NOTIFICATION (FCM TOKEN) ---
  static Future<void> saveFCMToken(String token) async {
    final User? currentUser = auth.currentUser;
    if (currentUser != null) {
      await firestore.collection('users').doc(currentUser.uid).set({
        'fcmToken': token,
      }, SetOptions(merge: true));
    }
  }

  static Future<String?> getReceiverToken(String receiverId) async {
    try {
      DocumentSnapshot doc = await firestore.collection('users').doc(receiverId).get();
      if (doc.exists && doc.data() != null) {
        var data = doc.data() as Map<String, dynamic>;
        return data['fcmToken'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // --- FUNGSI REAL-TIME DATA PASIEN & MEDIKASI ---
  static Stream<QuerySnapshot> getPatientsStream() {
    return firestore.collection('patients').orderBy('name').snapshots();
  }

  static Stream<QuerySnapshot> getMedicationsStream() {
    return firestore.collection('medications').snapshots();
  }

  static Future<void> administerMedication({
    required String medicationId, 
    required String nurseName, 
    required String time,
  }) async {
    await firestore.collection('medications').doc(medicationId).update({
      'status': 'Completed',
      'administeredBy': nurseName,
      'administeredTime': time,
    });
  }
}