import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/product.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import '../models/appointment.dart';
import '../models/pet_profile.dart';
import '../models/health_record.dart';
import '../models/forum_post.dart';
import '../models/nearby_service.dart';
import '../models/notification_item.dart';
import '../data/mock_data.dart';
import '../data/pet_photos.dart';
import '../services/notification_service.dart';

class AppProvider with ChangeNotifier {
  // SharedPreferences Keys
  static const String _keyCart = 'dog_app_cart';
  static const String _keyOrders = 'dog_app_orders';
  static const String _keyAppointments = 'dog_app_appointments';
  static const String _keyPetProfile = 'dog_app_pet_profile';
  static const String _keyHealthRecords = 'dog_app_health_records';
  static const String _keyForumPosts = 'dog_app_forum_posts';
  static const String _keyNotifications = 'dog_app_notifications';
  static const String _keyIsOnline = 'dog_app_is_online';
  static const String _keyLastBackup = 'dog_app_last_backup';
  static const String _keyWishlist = 'dog_app_wishlist';

  // State Fields
  List<Product> _products = [];
  List<CartItem> _cart = [];
  List<Product> _wishlist = [];

  List<Order> _orders = [];
  List<Appointment> _appointments = [];
  late PetProfile _petProfile;
  List<HealthRecord> _healthRecords = [];
  List<ForumPost> _forumPosts = [];
  List<NearbyService> _nearbyServices = [];
  List<NotificationItem> _notifications = [];
  bool _isOnline = true;
  String _lastBackupTime = 'Never synced';
  
  // Simulated Location details: San Francisco downtown defaults
  double _userLat = 37.788;
  double _userLng = -122.407;
  String _userAddress = 'Union Square, San Francisco, CA';

  final PhoneNotificationClient _notificationClient;
  Timer? _orderStatusTimer;
  bool _startupReminderSent = false;

  // Getters
  List<Product> get products => _products;
  List<CartItem> get cart => _cart;
  List<Product> get wishlist => _wishlist;
  List<Order> get orders => _orders;
  List<Appointment> get appointments => _appointments;
  PetProfile get petProfile => _petProfile;
  List<HealthRecord> get healthRecords => _healthRecords;
  List<ForumPost> get forumPosts => _forumPosts;
  List<NearbyService> get nearbyServices => _nearbyServices;
  List<NotificationItem> get notifications => _notifications;
  bool get isOnline => _isOnline;
  String get lastBackupTime => _lastBackupTime;
  double get userLat => _userLat;
  double get userLng => _userLng;
  String get userAddress => _userAddress;

  int get pendingSyncCount {
    if (_isOnline) return 0;
    // Number of un-synced nodes is length of modified caches
    return _cart.length +
        _orders.where((o) => o.status != 'delivered').length +
        _appointments.length +
        _healthRecords.length;
  }

  int get unreadNotificationsCount => _notifications.where((n) => !n.read).length;

  bool get phoneNotificationsEnabled => _notificationClient.notificationsEnabled;

  bool hasVaccineRecord(String keyword) {
    final needle = keyword.toLowerCase();
    return _healthRecords.any(
      (r) => r.type == 'vaccine' && r.title.toLowerCase().contains(needle),
    );
  }

  List<String> get dueVaccines {
    final due = <String>[];
    if (!hasVaccineRecord('rabies')) {
      due.add('Rabies Booster (3-Year)');
    }
    if (!hasVaccineRecord('bordetella') && !hasVaccineRecord('kennel')) {
      due.add('Bordetella Annual Shot (Kennel Cough)');
    }
    return due;
  }

  AppProvider({PhoneNotificationClient? notificationClient})
      : _notificationClient =
            notificationClient ?? PhoneNotificationService.instance {
    _petProfile = PetProfile(
      id: 'pet_default',
      name: 'Cooper',
      breed: 'Golden Retriever',
      age: 3,
      weight: 28.5,
      avatar: goldenRetrieverPhoto,
    );
    _initializeData();
    _startOrderStatusTimer();
  }

  @override
  void dispose() {
    _orderStatusTimer?.cancel();
    super.dispose();
  }

  // --- Initializer and Persistence ---
  Future<void> _initializeData() async {
    _products = List.from(initialProducts);
    _nearbyServices = List.from(initialNearbyServices);

    try {
      final prefs = await SharedPreferences.getInstance();

      // IsOnline State
      _isOnline = prefs.getBool(_keyIsOnline) ?? true;
      _lastBackupTime = prefs.getString(_keyLastBackup) ?? 'Never synced';

      // Pet Profile
      final profileStr = prefs.getString(_keyPetProfile);
      if (profileStr != null) {
        _petProfile = PetProfile.fromJson(jsonDecode(profileStr) as Map<String, dynamic>);
      }

      // Cart
      final cartStr = prefs.getString(_keyCart);
      if (cartStr != null) {
        final decoded = jsonDecode(cartStr) as List<dynamic>;
        _cart = decoded.map((e) => CartItem.fromJson(e as Map<String, dynamic>)).toList();
      }

      // Wishlist
      final wishlistStr = prefs.getString(_keyWishlist);
      if (wishlistStr != null) {
        final decoded = jsonDecode(wishlistStr) as List<dynamic>;
        _wishlist = decoded.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
      }

      // Orders
      final ordersStr = prefs.getString(_keyOrders);
      if (ordersStr != null) {
        final decoded = jsonDecode(ordersStr) as List<dynamic>;
        _orders = decoded.map((e) => Order.fromJson(e as Map<String, dynamic>)).toList();
      }

      // Appointments
      final apptStr = prefs.getString(_keyAppointments);
      if (apptStr != null) {
        final decoded = jsonDecode(apptStr) as List<dynamic>;
        _appointments = decoded.map((e) => Appointment.fromJson(e as Map<String, dynamic>)).toList();
      }

      // Health Records
      final recordsStr = prefs.getString(_keyHealthRecords);
      if (recordsStr != null) {
        final decoded = jsonDecode(recordsStr) as List<dynamic>;
        _healthRecords = decoded.map((e) => HealthRecord.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        // Seed initial records
        _healthRecords = [
          HealthRecord(
            id: 'hr_1',
            petId: _petProfile.id,
            type: 'vaccine',
            date: '2026-04-10',
            title: 'Rabies Booster Shot',
            details: 'Administered at SF Pet Clinic, next dose due in 2029.',
            value: '3-Year booster',
          ),
          HealthRecord(
            id: 'hr_2',
            petId: _petProfile.id,
            type: 'weight',
            date: '2026-05-15',
            title: 'Monthly Weight Check',
            details: 'Ideal weight maintained.',
            value: '28.5 kg',
          ),
          HealthRecord(
            id: 'hr_3',
            petId: _petProfile.id,
            type: 'medication',
            date: '2026-06-01',
            title: 'Flea & Tick Preventive',
            details: 'Oral tablet chewed successfully.',
            value: '1 Capsule',
          ),
        ];
      }

      // Forum Posts
      final postsStr = prefs.getString(_keyForumPosts);
      if (postsStr != null) {
        final decoded = jsonDecode(postsStr) as List<dynamic>;
        _forumPosts = decoded.map((e) => ForumPost.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        _forumPosts = List.from(initialForumPosts);
      }

      // Notifications
      final notesStr = prefs.getString(_keyNotifications);
      if (notesStr != null) {
        final decoded = jsonDecode(notesStr) as List<dynamic>;
        _notifications = decoded.map((e) => NotificationItem.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        _notifications = [
          NotificationItem(
            id: 'nt_1',
            title: '🏷️ Summer Pet Supply Sale Out!',
            message: 'Get 20% off all raw recipes & puzzle toy feeders this week!',
            type: 'sale',
            createdAt: DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
            read: false,
          ),
          NotificationItem(
            id: 'nt_2',
            title: '🩺 Complete Dr. Sarah Consultation Profile',
            message: 'You can now book online telehealth appointments directly.',
            type: 'appointment',
            createdAt: DateTime.now().subtract(const Duration(hours: 12)).toIso8601String(),
            read: true,
          ),
        ];
      }
    } catch (e) {
      debugPrint('Error loading saved state, using presets: $e');
    }

    _recalculateDistances();
    notifyListeners();

    await _notificationClient.init();
    _sendStartupCareReminders();
  }

  Future<bool> enablePhoneNotifications() async {
    final granted = await _notificationClient.requestPermission();
    notifyListeners();
    return granted;
  }

  void _sendStartupCareReminders() {
    if (_startupReminderSent) return;
    _startupReminderSent = true;

    final due = dueVaccines;
    if (due.isNotEmpty) {
      final title = '💉 Vaccination Due for ${_petProfile.name}';
      final message =
          '${due.join(', ')} booster is due for ${_petProfile.name} (${_petProfile.breed}). Book a Tele-Vet check or log the shot in Health Diary.';
      unawaited(
        _notificationClient.showNow(
          id: 9001,
          title: title,
          body: message,
          category: AlertCategory.vaccine,
          payload: 'vaccines',
          summaryText: '${_petProfile.name} • Vaccine Reminder',
        ),
      );

      final hasUnreadDue = _notifications.any(
        (n) => !n.read && n.type == 'vaccine',
      );
      if (!hasUnreadDue) {
        _recordInAppNotification(title, message, 'vaccine');
      }
    }
  }

  void sendVaccinationReminderAlert() {
    final due = dueVaccines;
    if (due.isEmpty) {
      triggerPushNotification(
        '🛡️ ${_petProfile.name} Vaccines Up to Date',
        'All tracked core vaccinations (Rabies, DHPP, Bordetella) are active in ${_petProfile.name}\'s Health Diary.',
        'vaccine',
        category: AlertCategory.vaccine,
        payload: 'vaccines',
        summaryText: 'Core Immunizations Active',
      );
      return;
    }

    triggerPushNotification(
      '💉 Vaccination Due for ${_petProfile.name}',
      '${due.join(', ')} due for ${_petProfile.name} (${_petProfile.breed}). Schedule a Tele-Vet consultation or log completion.',
      'vaccine',
      category: AlertCategory.vaccine,
      payload: 'vaccines',
      summaryText: 'Booster Due',
    );
  }

  Future<void> _saveCart() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyCart, jsonEncode(_cart.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveWishlist() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyWishlist, jsonEncode(_wishlist.map((e) => e.toJson()).toList()));
  }

  void toggleWishlist(Product product) {
    final idx = _wishlist.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      _wishlist.removeAt(idx);
    } else {
      _wishlist.add(product);
    }
    _saveWishlist();
    notifyListeners();
  }

  bool isProductWishlisted(String id) {
    return _wishlist.any((p) => p.id == id);
  }

  Future<void> _saveOrders() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyOrders, jsonEncode(_orders.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveAppointments() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyAppointments, jsonEncode(_appointments.map((e) => e.toJson()).toList()));
  }

  Future<void> _savePetProfile() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyPetProfile, jsonEncode(_petProfile.toJson()));
  }

  Future<void> _saveHealthRecords() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyHealthRecords, jsonEncode(_healthRecords.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveForumPosts() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyForumPosts, jsonEncode(_forumPosts.map((e) => e.toJson()).toList()));
  }

  Future<void> _saveNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyNotifications, jsonEncode(_notifications.map((e) => e.toJson()).toList()));
  }

  // --- Express Shop Actions ---
  void addToCart(Product product, [int qty = 1]) {
    final idx = _cart.indexWhere((item) => item.product.id == product.id);
    if (idx >= 0) {
      _cart[idx].quantity += qty;
    } else {
      _cart.add(CartItem(product: product, quantity: qty));
    }
    _saveCart();
    
    if (Random().nextDouble() > 0.7) {
      triggerPushNotification(
        '⚡ Buy It Now Offer!',
        'Add one more grooming supply to claim a free shipping tier.',
        'sale',
      );
    }
    notifyListeners();
  }

  void removeFromCart(String productId) {
    _cart.removeWhere((item) => item.product.id == productId);
    _saveCart();
    notifyListeners();
  }

  void updateCartQuantity(String productId, int qty) {
    if (qty <= 0) {
      removeFromCart(productId);
      return;
    }
    final idx = _cart.indexWhere((item) => item.product.id == productId);
    if (idx >= 0) {
      _cart[idx].quantity = qty;
      _saveCart();
      notifyListeners();
    }
  }

  void clearCart() {
    _cart.clear();
    _saveCart();
    notifyListeners();
  }

  Order placeOrder({required String cardBrand, required String last4, required String address}) {
    final double total = _cart.fold(0.0, (sum, item) => sum + (item.product.price * item.quantity));
    final String cleanTotal = total.toStringAsFixed(2);
    final double grandTotal = double.parse(cleanTotal);

    final newOrder = Order(
      id: 'ord_${1000 + Random().nextInt(9000)}',
      items: List.from(_cart),
      totalAmount: grandTotal,
      status: 'processing',
      createdAt: DateTime.now().toIso8601String(),
      cardBrand: cardBrand,
      last4: last4,
      deliveryAddress: address,
      trackingStep: 0,
    );

    _orders.insert(0, newOrder);
    clearCart();
    _saveOrders();

    addHealthRecord(
      'appointment',
      'Order Placed: #${newOrder.id}',
      'Bought ${newOrder.items.length} items. Tracking delivery.',
      '₹$cleanTotal',
      false,
    );

    final itemsSummary = _formatOrderItems(newOrder.items);
    triggerPushNotification(
      '🛍️ Order #${newOrder.id} Placed!',
      '$itemsSummary • Total ₹$cleanTotal ($cardBrand ••$last4). Delivering to: $address.',
      'order',
      category: AlertCategory.order,
      payload: 'orders',
      summaryText: 'Order Confirmed • ₹$cleanTotal',
    );

    notifyListeners();
    return newOrder;
  }

  void cancelOrder(String orderId) {
    final idx = _orders.indexWhere((order) => order.id == orderId);
    if (idx < 0) return;
    final order = _orders[idx];
    _orders.removeAt(idx);
    _saveOrders();

    final itemsSummary = _formatOrderItems(order.items);
    triggerPushNotification(
      '❌ Order #${order.id} Cancelled',
      'Refund of ₹${order.totalAmount.toStringAsFixed(2)} initiated for $itemsSummary.',
      'order',
      category: AlertCategory.order,
      payload: 'orders',
      summaryText: 'Refund Initiated',
    );
    notifyListeners();
  }

  String _formatOrderItems(List<CartItem> items) {
    if (items.isEmpty) return 'Pet order';
    final first = '${items.first.product.name} ×${items.first.quantity}';
    if (items.length == 1) return first;
    return '$first (+${items.length - 1} more)';
  }

  void _startOrderStatusTimer() {
    // Progress orders tracking steps every 30 seconds for nicer Flutter feedback
    _orderStatusTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      bool changed = false;
      _orders = _orders.map((order) {
        if (order.status != 'delivered') {
          changed = true;
          int nextStep = order.trackingStep + 1;
          String nextStatus = 'processing';
          final itemsSummary = _formatOrderItems(order.items);
          final totalStr = order.totalAmount.toStringAsFixed(2);
          if (nextStep == 1) {
            nextStatus = 'confirmed';
            triggerPushNotification(
              '✅ Order #${order.id} Confirmed',
              '$itemsSummary (₹$totalStr) is packed and ready for dispatch to ${order.deliveryAddress}.',
              'order',
              category: AlertCategory.order,
              payload: 'orders',
              summaryText: 'Preparing Dispatch',
            );
          } else if (nextStep == 2) {
            nextStatus = 'shipping';
            triggerPushNotification(
              '🚚 Order #${order.id} Arriving Soon!',
              'Out for delivery: $itemsSummary is on its way to ${order.deliveryAddress}.',
              'order',
              category: AlertCategory.order,
              payload: 'orders',
              summaryText: 'Out for Delivery',
            );
          } else if (nextStep >= 3) {
            nextStep = 3;
            nextStatus = 'delivered';
            triggerPushNotification(
              '📦 Order #${order.id} Delivered!',
              '$itemsSummary delivered safely to ${order.deliveryAddress}. Paid: ₹$totalStr.',
              'order',
              category: AlertCategory.order,
              payload: 'orders',
              summaryText: 'Delivered',
            );
          }
          return Order(
            id: order.id,
            items: order.items,
            totalAmount: order.totalAmount,
            status: nextStatus,
            createdAt: order.createdAt,
            cardBrand: order.cardBrand,
            last4: order.last4,
            deliveryAddress: order.deliveryAddress,
            trackingStep: nextStep,
          );
        }
        return order;
      }).toList();

      if (changed) {
        _saveOrders();
        notifyListeners();
      }
    });
  }

  // --- Tele-Vet Clinic Actions ---
  void bookAppointment(String doctorId, String dateTimeStr, String reason) {
    final doc = initialDoctors.firstWhere((d) => d.id == doctorId);
    
    final newAppt = Appointment(
      id: 'apt_${1000 + Random().nextInt(9000)}',
      doctorId: doctorId,
      doctorName: doc.name,
      doctorImage: doc.image,
      petName: _petProfile.name,
      dateTime: dateTimeStr,
      reason: reason,
      status: 'upcoming',
      chatHistory: [],
    );

    _appointments.insert(0, newAppt);
    _saveAppointments();

    addHealthRecord(
      'appointment',
      'Scheduled Vet Consult',
      'Meeting with ${newAppt.doctorName} for $reason.',
      dateTimeStr.split('T')[0],
      false,
    );

    final readableSlot = dateTimeStr.replaceAll('T', ' ');
    triggerPushNotification(
      '🩺 Vet Consultation Booked!',
      '${doc.name} for ${_petProfile.name} on $readableSlot. Reason: $reason.',
      'appointment',
      category: AlertCategory.consultation,
      payload: 'vet',
      summaryText: 'Tele-Vet • ₹${doc.consultationFee.toStringAsFixed(0)}',
    );

    final slotDate = _parseAppointmentSlot(dateTimeStr);
    final now = DateTime.now();
    final reminderAt = slotDate != null &&
            slotDate.subtract(const Duration(minutes: 15)).isAfter(now)
        ? slotDate.subtract(const Duration(minutes: 15))
        : now.add(const Duration(seconds: 15));
    unawaited(
      _notificationClient.scheduleAlert(
        id: newAppt.id.hashCode & 0x7fffffff,
        title: '⏰ Vet Consultation Reminder',
        body:
            'Upcoming session with ${doc.name} for ${_petProfile.name} ($readableSlot) — $reason.',
        scheduledAt: reminderAt,
        category: AlertCategory.consultation,
        payload: 'vet',
        summaryText: 'Tele-Vet Reminder',
      ),
    );

    notifyListeners();
  }

  DateTime? _parseAppointmentSlot(String dateTimeStr) {
    final parts = dateTimeStr.split('T');
    if (parts.length != 2) return null;
    final date = DateTime.tryParse(parts[0]);
    if (date == null) return null;
    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(parts[1].trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour < 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  void cancelAppointment(String apptId) {
    final idx = _appointments.indexWhere((a) => a.id == apptId);
    if (idx >= 0) {
      final appt = _appointments[idx];
      _appointments.removeAt(idx);
      _saveAppointments();
      unawaited(_notificationClient.cancel(appt.id.hashCode & 0x7fffffff));
      triggerPushNotification(
        '🩺 Consultation Cancelled',
        'Your appointment with ${appt.doctorName} for ${appt.petName} (${appt.dateTime.replaceAll('T', ' ')}) was cancelled.',
        'appointment',
        category: AlertCategory.consultation,
        payload: 'vet',
        summaryText: 'Appointment Cancelled',
      );
      notifyListeners();
    }
  }

  // Live Chat Telehealth Auto-Responder
  Future<void> sendChatMessage(String apptId, String text) async {
    final idx = _appointments.indexWhere((a) => a.id == apptId);
    if (idx < 0) return;

    final appt = _appointments[idx];
    
    // Add user message
    final userMsg = {
      'role': 'user',
      'text': text,
      'timestamp': DateTime.now().toIso8601String(),
    };
    
    final updatedChat = List<Map<String, dynamic>>.from(appt.chatHistory)..add(userMsg);
    
    _appointments[idx] = Appointment(
      id: appt.id,
      doctorId: appt.doctorId,
      doctorName: appt.doctorName,
      doctorImage: appt.doctorImage,
      petName: appt.petName,
      dateTime: appt.dateTime,
      reason: appt.reason,
      status: appt.status,
      consultationNotes: appt.consultationNotes,
      prescription: appt.prescription,
      chatHistory: updatedChat,
    );
    notifyListeners();

    // Trigger simulated response delay
    await Future.delayed(const Duration(milliseconds: 1200));

    // Formulate response
    final queryLower = text.toLowerCase();
    String responseText = '';

    if (queryLower.contains('stool') || queryLower.contains('diarrhea') || queryLower.contains('vomit') || queryLower.contains('stomach')) {
      responseText = '🩺 **${appt.doctorName}**: For digestive upsets like loose stools or vomiting, I recommend putting **${_petProfile.name}** on a 12-hour fast from solid foods. Ensure constant access to fresh water. Afterward, start a bland diet of boiled boneless white meat chicken (or turkey) mixed 1:1 with cooked white rice. Adding 1-2 tablespoons of plain canned pumpkin (not pie mix) can also help firm the stool. Monitor for lethargy or blood in stool, which are red flags!';
    } else if (queryLower.contains('diet') || queryLower.contains('raw') || queryLower.contains('beef') || queryLower.contains('feed')) {
      responseText = '🩺 **${appt.doctorName}**: Transitioning to a raw diet should be handled gradually over 7 to 10 days. Start by introducing 10% raw meat (commercial grade is safest to ensure balanced vitamins/calcium) and reducing dry kibble by 10%. Increase the raw proportion by 10% daily. Keep a close eye on digestives. Pumpkin paste is excellent to smooth this transition. Let\'s evaluate stools in a week!';
    } else if (queryLower.contains('vaccine') || queryLower.contains('booster') || queryLower.contains('shot') || queryLower.contains('rabies')) {
      responseText = '🩺 **${appt.doctorName}**: Core vaccinations are vital! For a ${_petProfile.age}-year-old Golden Retriever, the Rabies and DHPP boosters are usually administered every 3 years. The Bordetella (Kennel Cough) vaccine is an annual booster and is highly recommended if you visit boarding resorts or groomers. I see on your Health Log that Bordetella might be due soon.';
    } else {
      responseText = '🩺 **${appt.doctorName} (Simulation Mode)**: Welcome! I am reviewing your query regarding **${_petProfile.name}** (a friendly ${_petProfile.age}-year-old ${_petProfile.breed}). Make sure ${_petProfile.name} is resting and has plenty of fresh fluids. Keep symptoms monitored. If you notice persistent lethargy, difficulty breathing, or severe pain, please go directly to the nearest emergency hospital!';
    }

    final modelMsg = {
      'role': 'model',
      'text': responseText,
      'timestamp': DateTime.now().toIso8601String(),
    };

    final finalChat = List<Map<String, dynamic>>.from(_appointments[idx].chatHistory)..add(modelMsg);

    _appointments[idx] = Appointment(
      id: appt.id,
      doctorId: appt.doctorId,
      doctorName: appt.doctorName,
      doctorImage: appt.doctorImage,
      petName: appt.petName,
      dateTime: appt.dateTime,
      reason: appt.reason,
      status: appt.status,
      consultationNotes: appt.consultationNotes,
      prescription: appt.prescription,
      chatHistory: finalChat,
    );

    _saveAppointments();
    final cleanReply = responseText.replaceAll('**', '');
    unawaited(
      _notificationClient.showNow(
        title: '💬 ${appt.doctorName} Replied',
        body: cleanReply,
        category: AlertCategory.consultation,
        payload: 'vet',
        summaryText: 'Tele-Vet Chat • ${appt.petName}',
      ),
    );
    notifyListeners();
  }

  // --- Health Record Logging ---
  void addHealthRecord(
    String type,
    String title,
    String details, [
    dynamic value,
    bool notify = true,
  ]) {
    final newRec = HealthRecord(
      id: 'rec_${100000 + Random().nextInt(900000)}',
      petId: _petProfile.id,
      type: type,
      date: DateTime.now().toIso8601String().split('T')[0],
      title: title,
      details: details,
      value: value,
    );

    _healthRecords.insert(0, newRec);
    _saveHealthRecords();

    if (notify) {
      final valueSuffix = value != null ? ' ($value)' : '';
      final detailText = details.isNotEmpty ? ' $details' : '';
      if (type == 'vaccine') {
        triggerPushNotification(
          '💉 Vaccine Logged for ${_petProfile.name}',
          '$title$valueSuffix recorded.$detailText',
          'vaccine',
          category: AlertCategory.vaccine,
          payload: 'vaccines',
          summaryText: '${_petProfile.name} • Immunization',
        );
        unawaited(
          _notificationClient.scheduleAlert(
            id: newRec.id.hashCode & 0x7fffffff,
            title: '💉 Annual Booster Reminder: $title',
            body:
                '${_petProfile.name}\'s $title booster is due for review. Open Health Diary to log the next dose.',
            scheduledAt: DateTime.now().add(const Duration(days: 365)),
            category: AlertCategory.vaccine,
            payload: 'vaccines',
            summaryText: 'Booster Due',
          ),
        );
      } else if (type == 'medication') {
        triggerPushNotification(
          '💊 Medication Logged for ${_petProfile.name}',
          '$title$valueSuffix.$detailText',
          'vaccine',
          category: AlertCategory.vaccine,
          payload: 'vaccines',
          summaryText: 'Pet Medication',
        );
      } else if (type == 'weight') {
        triggerPushNotification(
          '⚖️ Weight Check Logged for ${_petProfile.name}',
          '$title$valueSuffix.$detailText',
          'vaccine',
          category: AlertCategory.vaccine,
          payload: 'vaccines',
          summaryText: 'Health Metric',
        );
      } else {
        triggerPushNotification(
          '📋 Health Record Added: $title',
          '${_petProfile.name}$valueSuffix.$detailText',
          'appointment',
          category: AlertCategory.consultation,
          payload: 'vet',
          summaryText: 'Health Diary',
        );
      }
    }

    notifyListeners();
  }

  void deleteHealthRecord(String recordId) {
    _healthRecords.removeWhere((r) => r.id == recordId);
    _saveHealthRecords();
    notifyListeners();
  }

  // --- Forum Actions ---
  void addForumPost(String title, String content, String category) {
    final newPost = ForumPost(
      id: 'post_${100000 + Random().nextInt(900000)}',
      author: 'You (Pet Owner)',
      authorAvatar: _petProfile.avatar,
      title: title,
      content: content,
      category: category,
      likes: 0,
      likedBy: [],
      comments: [],
      createdAt: DateTime.now().toIso8601String(),
    );

    _forumPosts.insert(0, newPost);
    _saveForumPosts();
    triggerPushNotification(
      '💬 Forum Post Added!',
      'Your tip has been published to the community board.',
      'system',
    );
    notifyListeners();
  }

  void addForumComment(String postId, String content) {
    final idx = _forumPosts.indexWhere((p) => p.id == postId);
    if (idx >= 0) {
      final post = _forumPosts[idx];
      final newComment = ForumComment(
        id: 'c_${100000 + Random().nextInt(900000)}',
        author: 'You (Pet Owner)',
        authorAvatar: _petProfile.avatar,
        content: content,
        createdAt: DateTime.now().toIso8601String(),
      );

      final updatedComments = List<ForumComment>.from(post.comments)..add(newComment);
      
      _forumPosts[idx] = ForumPost(
        id: post.id,
        author: post.author,
        authorAvatar: post.authorAvatar,
        title: post.title,
        content: post.content,
        category: post.category,
        likes: post.likes,
        likedBy: post.likedBy,
        comments: updatedComments,
        createdAt: post.createdAt,
      );
      _saveForumPosts();
      notifyListeners();
    }
  }

  void likeForumPost(String postId) {
    final idx = _forumPosts.indexWhere((p) => p.id == postId);
    if (idx >= 0) {
      final post = _forumPosts[idx];
      final userHasLiked = post.likedBy.contains('current_user');
      
      final updatedLikedBy = List<String>.from(post.likedBy);
      int newLikes = post.likes;

      if (userHasLiked) {
        updatedLikedBy.remove('current_user');
        newLikes = max(0, newLikes - 1);
      } else {
        updatedLikedBy.add('current_user');
        newLikes += 1;
      }

      _forumPosts[idx] = ForumPost(
        id: post.id,
        author: post.author,
        authorAvatar: post.authorAvatar,
        title: post.title,
        content: post.content,
        category: post.category,
        likes: newLikes,
        likedBy: updatedLikedBy,
        comments: post.comments,
        createdAt: post.createdAt,
      );
      _saveForumPosts();
      notifyListeners();
    }
  }

  // --- Companion Maps Geocoding & Recalibration ---
  void setManualCoordinates(double lat, double lng, String address) {
    _userLat = lat;
    _userLng = lng;
    _userAddress = address;
    _recalculateDistances();
    triggerPushNotification(
      '📍 Location Relocated',
      'Recalculating distances to nearby groomers & sitters...',
      'system',
    );
    notifyListeners();
  }

  void setNearbyServices(List<NearbyService> services) {
    _nearbyServices = services;
    notifyListeners();
  }

  void requestUserLocation() {
    // Simulate coordinates calibration shifting positions
    // Select a random mock preset city coordinates: Seattle, Los Angeles, NY, SF
    final presets = [
      {'lat': 37.788, 'lng': -122.407, 'addr': 'Union Square, San Francisco, CA'},
      {'lat': 47.606, 'lng': -122.332, 'addr': 'Pike Place Market, Seattle, WA'},
      {'lat': 34.052, 'lng': -118.243, 'addr': 'Grand Central Market, Los Angeles, CA'},
      {'lat': 40.712, 'lng': -74.006, 'addr': 'Times Square, New York, NY'},
    ];
    
    // Choose one other than the current if possible
    final currentIdx = presets.indexWhere((element) => element['lat'] == _userLat);
    int newIdx = (currentIdx + 1) % presets.length;
    final pick = presets[newIdx];

    _userLat = pick['lat'] as double;
    _userLng = pick['lng'] as double;
    _userAddress = pick['addr'] as String;

    _recalculateDistances();
    triggerPushNotification(
      '📍 Location Sync',
      'Your nearby pet stores, hospitals, and sitters have been calibrated to $_userAddress.',
      'system',
    );
    notifyListeners();
  }

  // Recalculates distances from center userLat/userLng using the Spherical Law of Cosines
  void _recalculateDistances() {
    _nearbyServices = _nearbyServices.map((srv) {
      final double radlat1 = pi * _userLat / 180;
      final double radlat2 = pi * srv.lat / 180;
      final double theta = _userLng - srv.lng;
      final double radtheta = pi * theta / 180;
      
      double dist = sin(radlat1) * sin(radlat2) + cos(radlat1) * cos(radlat2) * cos(radtheta);
      if (dist > 1) dist = 1;
      dist = acos(dist);
      dist = dist * 180 / pi;
      dist = dist * 60 * 1.1515 * 1.609344; // to kilometers
      
      final cleanDist = double.parse(dist.toStringAsFixed(1));

      return srv.copyWith(distance: cleanDist);
    }).toList();

    // Sort by proximity
    _nearbyServices.sort((a, b) => a.distance.compareTo(b.distance));
  }

  // --- Profile Identity Settings ---
  void updatePetProfile({
    required String name,
    required String breed,
    required int age,
    required double weight,
    required String avatar,
  }) {
    _petProfile = PetProfile(
      id: _petProfile.id,
      name: name,
      breed: breed,
      age: age,
      weight: weight,
      avatar: avatar,
    );
    _savePetProfile();
    triggerPushNotification(
      '🐕 Profile Updated',
      'Your dog\'s health parameters were cataloged or adjusted successfully.',
      'system',
    );
    notifyListeners();
  }

  // --- Push Notification Center Actions ---
  void _recordInAppNotification(String title, String message, String type) {
    final newNote = NotificationItem(
      id: 'nt_${100000 + Random().nextInt(900000)}',
      title: title,
      message: message,
      type: type,
      createdAt: DateTime.now().toIso8601String(),
      read: false,
    );

    _notifications.insert(0, newNote);
    _saveNotifications();
  }

  void triggerPushNotification(
    String title,
    String message,
    String type, {
    AlertCategory? category,
    String? payload,
    String? summaryText,
  }) {
    _recordInAppNotification(title, message, type);

    final resolvedCategory = category ??
        switch (type) {
          'order' => AlertCategory.order,
          'vaccine' => AlertCategory.vaccine,
          'appointment' => AlertCategory.consultation,
          _ => AlertCategory.general,
        };
    final resolvedPayload = payload ??
        switch (resolvedCategory) {
          AlertCategory.order => 'orders',
          AlertCategory.vaccine => 'vaccines',
          AlertCategory.consultation => 'vet',
          AlertCategory.general => 'settings',
        };

    unawaited(
      _notificationClient.showNow(
        title: title,
        body: message,
        category: resolvedCategory,
        payload: resolvedPayload,
        summaryText: summaryText,
      ),
    );
    notifyListeners();
  }

  void markNotificationAsRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx >= 0) {
      _notifications[idx] = _notifications[idx].copyWith(read: true);
      _saveNotifications();
      notifyListeners();
    }
  }

  void clearNotifications() {
    _notifications.clear();
    _saveNotifications();
    notifyListeners();
  }

  // --- Online Switch and Cloud Sync ---
  void toggleOnline() {
    _isOnline = !_isOnline;
    triggerPushNotification(
      _isOnline ? '📶 Connected to Gateway' : '✈️ Offline Mode Engaged',
      _isOnline
          ? 'Database online syncing active. Accessing cloud-backed repositories.'
          : 'Operating securely out of local storage cache. Pet records fully editable offline.',
      'system',
    );
    
    final prefsFuture = SharedPreferences.getInstance();
    prefsFuture.then((prefs) => prefs.setBool(_keyIsOnline, _isOnline));
    
    notifyListeners();
  }

  Future<void> performCloudBackup() async {
    if (!_isOnline) {
      throw Exception('Connect network to backup database safely.');
    }
    
    // Simulate backup delay
    await Future.delayed(const Duration(milliseconds: 1500));
    
    final now = DateTime.now();
    final String timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    _lastBackupTime = timeStr;

    final prefs = await SharedPreferences.getInstance();
    prefs.setString(_keyLastBackup, _lastBackupTime);

    triggerPushNotification(
      '☁️ Cloud Backup Success',
      'All pet clinic records, schedules, forum threads, and orders are 100% saved in the Firebase cloud.',
      'system',
    );

    notifyListeners();
  }
}
