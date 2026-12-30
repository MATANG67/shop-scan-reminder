import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/product.dart';
import 'reminder_message_builder.dart';

class PendingNotificationEntry {
  final int id;
  final String productId;
  final String title;
  final String body;

  const PendingNotificationEntry({
    required this.id,
    required this.productId,
    required this.title,
    required this.body,
  });
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String channelId = 'shop_scan_reminders';
  static const String channelName = 'Shop Scan Reminders';
  static const String channelDescription =
      'Playful reminders for unscanned or partially scanned shop products';
  static const String groupKey = 'shop_scan_pending';
  static const int summaryId = 999999;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _tapController =
      StreamController<String>.broadcast();

  bool _initialized = false;
  String? pendingTapProductId;

  Stream<String> get onProductTap => _tapController.stream;

  Future<void> init() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          pendingTapProductId = payload;
          _tapController.add(payload);
        }
      },
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.isNotEmpty) {
      pendingTapProductId = launchPayload;
    }

    _initialized = true;
  }

  Future<bool> requestPermission() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  static List<PendingNotificationEntry> buildPendingEntries(
    List<Product> products,
  ) {
    final entries = <PendingNotificationEntry>[];
    for (final product in products) {
      final msg = buildReminderMessage(product);
      if (msg == null) continue;
      entries.add(
        PendingNotificationEntry(
          id: product.id.hashCode & 0x7FFFFFFF,
          productId: product.id,
          title: msg.title,
          body: msg.body,
        ),
      );
    }
    return entries;
  }

  Future<int> showPendingReminders(List<Product> products) async {
    await init();
    final entries = buildPendingEntries(products);
    if (entries.isEmpty) return 0;

    for (final entry in entries) {
      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        groupKey: groupKey,
        styleInformation: BigTextStyleInformation(entry.body),
      );
      await _plugin.show(
        entry.id,
        entry.title,
        entry.body,
        NotificationDetails(android: androidDetails),
        payload: entry.productId,
      );
    }

    if (entries.length >= 2) {
      final summaryDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        groupKey: groupKey,
        setAsGroupSummary: true,
        styleInformation: InboxStyleInformation(
          entries.map((e) => e.body.replaceAll('\n', ' ')).toList(),
          contentTitle: 'Hey 🫵🏻👋🏻 ${entries.length} products need scanning',
          summaryText: '${entries.length} shop items pending',
        ),
      );
      await _plugin.show(
        summaryId,
        'Hey 🫵🏻👋🏻',
        '${entries.length} products still need scanning!',
        NotificationDetails(android: summaryDetails),
      );
    }

    return entries.length;
  }

  Future<void> cancelForProduct(String productId) async {
    await init();
    await _plugin.cancel(productId.hashCode & 0x7FFFFFFF);
  }
}
