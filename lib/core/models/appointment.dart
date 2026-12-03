class Appointment {
  final String id;
  final String doctorId;
  final String doctorName;
  final String doctorImage;
  final String petName;
  final String dateTime;
  final String reason;
  final String status; // 'upcoming' | 'completed' | 'active'
  final String? consultationNotes;
  final String? prescription;
  final List<Map<String, dynamic>> chatHistory;

  Appointment({
    required this.id,
    required this.doctorId,
    required this.doctorName,
    required this.doctorImage,
    required this.petName,
    required this.dateTime,
    required this.reason,
    required this.status,
    this.consultationNotes,
    this.prescription,
    this.chatHistory = const [],
  });

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'] as String,
      doctorId: json['doctorId'] as String,
      doctorName: json['doctorName'] as String,
      doctorImage: json['doctorImage'] as String,
      petName: json['petName'] as String,
      dateTime: json['dateTime'] as String,
      reason: json['reason'] as String,
      status: json['status'] as String,
      consultationNotes: json['consultationNotes'] as String?,
      prescription: json['prescription'] as String?,
      chatHistory: (json['chatHistory'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'doctorImage': doctorImage,
      'petName': petName,
      'dateTime': dateTime,
      'reason': reason,
      'status': status,
      'consultationNotes': consultationNotes,
      'prescription': prescription,
      'chatHistory': chatHistory,
    };
  }
}
