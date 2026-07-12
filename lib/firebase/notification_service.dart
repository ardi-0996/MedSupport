import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _notificationsPlugin.initialize(initializationSettings);

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
        
    await FirebaseMessaging.instance.requestPermission();

    String? fcmToken = await FirebaseMessaging.instance.getToken();
    if (fcmToken != null) {
      await FirebaseService.saveFCMToken(fcmToken);
    }
    
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      FirebaseService.saveFCMToken(newToken);
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        showChatNotification(
          id: message.hashCode,
          title: message.notification!.title ?? 'New Message',
          body: message.notification!.body ?? '',
        );
      }
    });
  }

  static Future<void> showChatNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'chat_channel_id',
      'Chat Notifications',
      channelDescription: 'Channel untuk notifikasi pesan masuk',
      importance: Importance.max,
      priority: Priority.high,
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    await _notificationsPlugin.show(
      id,
      title,
      body,
      notificationDetails, 
    );
  }

  static Future<void> sendPushNotification(String receiverId, String senderName, String message) async {
    try {
      String? receiverToken = await FirebaseService.getReceiverToken(receiverId);
      if (receiverToken == null) {
        print("⚠️ [FCM DEBUG] Gagal mengirim: Token HP penerima tidak ditemukan di Firestore.");
        return; 
      }

      // 🔥 PASTIKAN TOKEN DI BAWAH INI ADALAH TOKEN BARU DARI OAUTH PLAYGROUND (BERTAHAN 1 JAM)
      String serverAccessToken = 'ya29.a0AT3oNZ_-vr0LaL4dnRroU1cCKQweI9Kpd--_SJUdxhJf0_S3mgEafPpAWt2wQZ2u0zfvvSd9h8p7M4uGL1jQ3zxQnI8Sza0uUJOiif1SduyLXtPGqRgAmGgcOuv8KiVw7gifzb2c748-GFNjOxb8zVhPFDkcQsF6yOOQcyMlg0QpQQoDbBVMUvTTlO0KqCGBuwcv-soaCgYKAb8SARASFQHGX2MiSepnOrbnMt1Vbm9xeTc6Tg0206'; 
      String projectId = 'medsupportapp'; 

      var url = Uri.parse('https://fcm.googleapis.com/v1/projects/$projectId/messages:send');

      var payload = {
        "message": {
          "token": receiverToken,
          "notification": {
            "title": senderName,
            "body": message
          },
          "data": {
            "click_action": "FLUTTER_NOTIFICATION_CLICK",
            "senderId": FirebaseService.auth.currentUser?.uid ?? "",
          }
        }
      };

      // Eksekusi pengiriman request ke REST API Google Firebase v1
      var response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $serverAccessToken',
        },
        body: jsonEncode(payload),
      );

      // 🔥 LOG DIAGNOSTIK: Untuk melihat status pengiriman di Debug Console secara transparan
      print("🔴 [FCM DEBUG] Status Code: ${response.statusCode}");
      print("🔴 [FCM DEBUG] Response Body: ${response.body}");

    } catch (e) {
      print("❌ [FCM DEBUG] Terjadi Error System: $e");
    }
  }
}