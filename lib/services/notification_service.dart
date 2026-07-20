import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
    AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _notifications.initialize(settings);
  }

  static Future<void> showNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
    AndroidNotificationDetails(
      'cleancity_channel',
      'CleanCity Notifications',
      channelDescription: 'CleanCity app notifications',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }

  // Complaint status notification
  static Future<void> complaintStatusNotification(String status, String complaintId) async {
    String title = 'CleanCity — Complaint Update';
    String body = '';

    switch (status) {
      case 'inProgress':
        body = 'Complaint $complaintId par kaam shuru ho gaya! 🔧';
        break;
      case 'resolved':
        body = 'Complaint $complaintId resolve ho gayi! ✅';
        break;
      case 'rejected':
        body = 'Complaint $complaintId reject ho gayi ❌';
        break;
      default:
        body = 'Complaint $complaintId ka status update hua';
    }

    await showNotification(title: title, body: body);
  }

  // Complaint submit notification
  static Future<void> complaintSubmittedNotification(String complaintId) async {
    await showNotification(
      title: 'CleanCity — Complaint Submitted! 🗑️',
      body: 'Tumhari complaint $complaintId successfully submit ho gayi!',
    );
  }
}