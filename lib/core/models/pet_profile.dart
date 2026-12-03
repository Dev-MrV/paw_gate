class PetProfile {
  final String id;
  final String name;
  final String breed;
  final int age;
  final double weight;
  final String avatar;

  PetProfile({
    required this.id,
    required this.name,
    required this.breed,
    required this.age,
    required this.weight,
    required this.avatar,
  });

  factory PetProfile.fromJson(Map<String, dynamic> json) {
    return PetProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      breed: json['breed'] as String,
      age: json['age'] as int,
      weight: (json['weight'] as num).toDouble(),
      avatar: json['avatar'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'breed': breed,
      'age': age,
      'weight': weight,
      'avatar': avatar,
    };
  }

  PetProfile copyWith({
    String? id,
    String? name,
    String? breed,
    int? age,
    double? weight,
    String? avatar,
  }) {
    return PetProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      breed: breed ?? this.breed,
      age: age ?? this.age,
      weight: weight ?? this.weight,
      avatar: avatar ?? this.avatar,
    );
  }
}
