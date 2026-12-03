class NearbyService {
  final String id;
  final String name;
  final String type; // 'grooming' | 'hospital' | 'store' | 'boarding'
  final String address;
  final double distance;
  final String image;
  final double rating;
  final String contact;
  final String statusText;
  final double lat;
  final double lng;

  NearbyService({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.distance,
    required this.image,
    required this.rating,
    required this.contact,
    required this.statusText,
    required this.lat,
    required this.lng,
  });

  factory NearbyService.fromJson(Map<String, dynamic> json) {
    return NearbyService(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      address: json['address'] as String,
      distance: (json['distance'] as num).toDouble(),
      image: json['image'] as String,
      rating: (json['rating'] as num).toDouble(),
      contact: json['contact'] as String,
      statusText: json['statusText'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'address': address,
      'distance': distance,
      'image': image,
      'rating': rating,
      'contact': contact,
      'statusText': statusText,
      'lat': lat,
      'lng': lng,
    };
  }

  NearbyService copyWith({
    String? id,
    String? name,
    String? type,
    String? address,
    double? distance,
    String? image,
    double? rating,
    String? contact,
    String? statusText,
    double? lat,
    double? lng,
  }) {
    return NearbyService(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      address: address ?? this.address,
      distance: distance ?? this.distance,
      image: image ?? this.image,
      rating: rating ?? this.rating,
      contact: contact ?? this.contact,
      statusText: statusText ?? this.statusText,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
    );
  }
}
