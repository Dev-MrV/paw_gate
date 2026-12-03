import 'cart_item.dart';

class Order {
  final String id;
  final List<CartItem> items;
  final double totalAmount;
  final String status; // 'processing' | 'confirmed' | 'shipping' | 'delivered'
  final String createdAt;
  final String cardBrand;
  final String last4;
  final String deliveryAddress;
  final int trackingStep; // 0, 1, 2, 3

  Order({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    required this.cardBrand,
    required this.last4,
    required this.deliveryAddress,
    required this.trackingStep,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      items: (json['items'] as List<dynamic>)
          .map((item) => CartItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      totalAmount: (json['totalAmount'] as num).toDouble(),
      status: json['status'] as String,
      createdAt: json['createdAt'] as String,
      cardBrand: json['cardBrand'] as String,
      last4: json['last4'] as String,
      deliveryAddress: json['deliveryAddress'] as String,
      trackingStep: json['trackingStep'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'items': items.map((item) => item.toJson()).toList(),
      'totalAmount': totalAmount,
      'status': status,
      'createdAt': createdAt,
      'cardBrand': cardBrand,
      'last4': last4,
      'deliveryAddress': deliveryAddress,
      'trackingStep': trackingStep,
    };
  }
}
