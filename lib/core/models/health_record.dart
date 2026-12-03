class HealthRecord {
  final String id;
  final String petId;
  final String type; // 'vaccine' | 'weight' | 'medication' | 'appointment'
  final String date;
  final String title;
  final String details;
  final dynamic value; // String or double (e.g. weight value, dose capsule details)

  HealthRecord({
    required this.id,
    required this.petId,
    required this.type,
    required this.date,
    required this.title,
    required this.details,
    this.value,
  });

  factory HealthRecord.fromJson(Map<String, dynamic> json) {
    return HealthRecord(
      id: json['id'] as String,
      petId: json['petId'] as String,
      type: json['type'] as String,
      date: json['date'] as String,
      title: json['title'] as String,
      details: json['details'] as String,
      value: json['value'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'petId': petId,
      'type': type,
      'date': date,
      'title': title,
      'details': details,
      'value': value,
    };
  }
}
