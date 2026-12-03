class Doctor {
  final String id;
  final String name;
  final String specialty;
  final double rating;
  final String image;
  final List<String> availability;
  final double consultationFee;
  final String description;

  Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.image,
    required this.availability,
    required this.consultationFee,
    required this.description,
  });

  factory Doctor.fromJson(Map<String, dynamic> json) {
    return Doctor(
      id: json['id'] as String,
      name: json['name'] as String,
      specialty: json['specialty'] as String,
      rating: (json['rating'] as num).toDouble(),
      image: json['image'] as String,
      availability: (json['availability'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      consultationFee: (json['consultationFee'] as num).toDouble(),
      description: json['description'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'specialty': specialty,
      'rating': rating,
      'image': image,
      'availability': availability,
      'consultationFee': consultationFee,
      'description': description,
    };
  }
}
