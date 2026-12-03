import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

enum AlertCategory { order, vaccine, consultation, general }

/// Abstraction for dispatching native device notifications so providers can be
/// unit-tested without platform channels.
abstract interface class PhoneNotificationClient {
  bool get notificationsEnabled;

  Future<void> init({void Function(String? payload)? onTap});

  Future<bool> requestPermission();

  Future<void> showNow({
    required String title,
    required String body,
    required AlertCategory category,
    int? id,
    String? payload,
    String? summaryText,
  });

  Future<void> scheduleAlert({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required AlertCategory category,
    String? payload,
    String? summaryText,
  });

  Future<void> cancel(int id);
}

class PhoneNotificationService implements PhoneNotificationClient {
  PhoneNotificationService._();

  static final PhoneNotificationService instance = PhoneNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _tzInitialized = false;
  bool _notificationsEnabled = true;
  int _nextId = 1000;
  void Function(String? payload)? _onTap;

  @override
  bool get notificationsEnabled => _notificationsEnabled;

  void setOnTapHandler(void Function(String? payload)? onTap) {
    _onTap = onTap;
  }

  @override
  Future<void> init({void Function(String? payload)? onTap}) async {
    if (onTap != null) {
      _onTap = onTap;
    }
    if (_initialized) return;

    try {
      if (!_tzInitialized) {
        tz_data.initializeTimeZones();
        _tzInitialized = true;
      }

      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Open Paws Gate'),
        windows: WindowsInitializationSettings(
          appName: 'Paws Gate',
          appUserModelId: 'com.pawsgate.app',
          guid: 'a8d4e9b2-6c14-4d3e-8f5a-2b9c7e1d0f4a',
        ),
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (details) {
          _onTap?.call(details.payload);
        },
      );

      _initialized = true;
      await requestPermission();
    } catch (e) {
      debugPrint('PhoneNotificationService.init skipped: $e');
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      if (!_initialized) {
        await init();
      }
      if (kIsWeb) {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        final granted = await web?.requestNotificationsPermission();
        _notificationsEnabled = granted ?? _notificationsEnabled;
        return _notificationsEnabled;
      }

      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await android?.requestNotificationsPermission();
        final enabled = await android?.areNotificationsEnabled();
        _notificationsEnabled = granted ?? enabled ?? true;
        return _notificationsEnabled;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        _notificationsEnabled = granted ?? true;
        return _notificationsEnabled;
      }
    } catch (e) {
      debugPrint('Notification permission request failed: $e');
    }
    return _notificationsEnabled;
  }

  @override
  Future<void> showNow({
    required String title,
    required String body,
    required AlertCategory category,
    int? id,
    String? payload,
    String? summaryText,
  }) async {
    try {
      if (!_initialized) {
        await init();
      }
      if (!_initialized) return;

      final notificationId = id ?? _nextId++;
      await _plugin.show(
        id: notificationId,
        title: title,
        body: body,
        notificationDetails: _detailsFor(
          category: category,
          title: title,
          body: body,
          summaryText: summaryText,
        ),
        payload: payload,
      );
    } catch (e) {
      debugPrint('PhoneNotificationService.showNow error: $e');
    }
  }

  @override
  Future<void> scheduleAlert({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    required AlertCategory category,
    String? payload,
    String? summaryText,
  }) async {
    try {
      if (!_initialized) {
        await init();
      }
      if (!_initialized) return;

      final target = scheduledAt.isAfter(DateTime.now())
          ? scheduledAt
          : DateTime.now().add(const Duration(seconds: 5));
      final tzTarget = tz.TZDateTime.from(target.toUtc(), tz.UTC);

      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: tzTarget,
        notificationDetails: _detailsFor(
          category: category,
          title: title,
          body: body,
          summaryText: summaryText,
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
      );
    } catch (e) {
      debugPrint('PhoneNotificationService.scheduleAlert error: $e');
    }
  }

  @override
  Future<void> cancel(int id) async {
    try {
      if (!_initialized) return;
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('PhoneNotificationService.cancel error: $e');
    }
  }

  NotificationDetails _detailsFor({
    required AlertCategory category,
    required String title,
    required String body,
    String? summaryText,
  }) {
    final (channelId, channelName, channelDesc, defaultSummary) = switch (category) {
      AlertCategory.order => (
        'paws_orders',
        'Order & Delivery Updates',
        'Order confirmations, dispatch, arrival, and cancellation alerts',
        'PawMart Order Update',
      ),
      AlertCategory.vaccine => (
        'paws_vaccinations',
        'Dog Vaccination & Health',
        'Vaccination boosters, medication doses, and pet health alerts',
        'Pet Health & Vaccine',
      ),
      AlertCategory.consultation => (
        'paws_consultations',
        'Tele-Vet Consultations',
        'Vet appointment bookings, reminders, and doctor replies',
        'Tele-Vet Clinic',
      ),
      AlertCategory.general => (
        'paws_general',
        'Paws Gate Alerts',
        'Promotions, profile updates, and backup confirmations',
        'Paws Gate',
      ),
    };

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        ticker: 'Paws Gate',
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: summaryText ?? defaultSummary,
        ),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
      macOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }
}
