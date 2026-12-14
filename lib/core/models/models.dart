// ignore: dangling_library_doc_comments
/// Core data models for the application.

class Job {
  final String id;
  final String title;
  final String company;
  final String location;
  final int dailyPay;
  final List<String> skills;
  final String description;
  final List<String> requirements;
  final bool saved;
  final bool applied;
  final String? applicationId;
  final String? applicationStatus;
  final String? reviewRemarks;
  final String? projectType;
  final String? experienceLevel;

  Job({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.dailyPay,
    required this.skills,
    required this.description,
    required this.requirements,
    this.saved = false,
    this.applied = false,
    this.applicationId,
    this.applicationStatus,
    this.reviewRemarks,
    this.projectType,
    this.experienceLevel,
  });

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      company: json['company']?.toString() ?? json['companyName']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      dailyPay: (json['dailyPay'] as num?)?.toInt() ??
          (json['dailyWage'] as num?)?.toInt() ??
          (json['pay'] as num?)?.toInt() ??
          0,
      skills: (json['skills'] as List?)?.map((e) => e.toString()).toList() ?? [],
      description: json['description']?.toString() ?? '',
      requirements: (json['requirements'] as List?)?.map((e) => e.toString()).toList() ?? [],
      saved: json['saved'] == true,
      applied: json['applied'] == true,
      applicationId: json['applicationId']?.toString() ?? json['application_id']?.toString(),
      applicationStatus: json['applicationStatus']?.toString() ?? json['status']?.toString(),
      reviewRemarks: json['reviewRemarks']?.toString() ?? json['remarks']?.toString(),
      projectType: json['projectType']?.toString() ?? json['type']?.toString(),
      experienceLevel: json['experienceLevel']?.toString() ?? json['experience']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'company': company,
      'location': location,
      'dailyPay': dailyPay,
      'skills': skills,
      'description': description,
      'requirements': requirements,
      'saved': saved,
      'applied': applied,
      'applicationId': applicationId,
      'applicationStatus': applicationStatus,
      'reviewRemarks': reviewRemarks,
      'projectType': projectType,
      'experienceLevel': experienceLevel,
    };
  }

  Job copyWith({
    String? id,
    String? title,
    String? company,
    String? location,
    int? dailyPay,
    List<String>? skills,
    String? description,
    List<String>? requirements,
    bool? saved,
    bool? applied,
    String? applicationId,
    String? applicationStatus,
    String? reviewRemarks,
    String? projectType,
    String? experienceLevel,
  }) {
    return Job(
      id: id ?? this.id,
      title: title ?? this.title,
      company: company ?? this.company,
      location: location ?? this.location,
      dailyPay: dailyPay ?? this.dailyPay,
      skills: skills ?? this.skills,
      description: description ?? this.description,
      requirements: requirements ?? this.requirements,
      saved: saved ?? this.saved,
      applied: applied ?? this.applied,
      applicationId: applicationId ?? this.applicationId,
      applicationStatus: applicationStatus ?? this.applicationStatus,
      reviewRemarks: reviewRemarks ?? this.reviewRemarks,
      projectType: projectType ?? this.projectType,
      experienceLevel: experienceLevel ?? this.experienceLevel,
    );
  }
}

class WorkerProfile {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? profilePhotoUrl;
  final List<String> skills;
  final List<dynamic> education;
  final List<Map<String, dynamic>> experience;
  final String? location;
  final int? experienceYears;
  final String? resumeUrl;

  WorkerProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.profilePhotoUrl,
    this.skills = const [],
    this.education = const [],
    this.experience = const [],
    this.location,
    this.experienceYears,
    this.resumeUrl,
  });

  factory WorkerProfile.fromJson(Map<String, dynamic> json) {
    return WorkerProfile(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      profilePhotoUrl: json['profilePhotoUrl']?.toString() ?? json['avatarUrl']?.toString(),
      skills: (json['skills'] as List?)?.map((e) => e.toString()).toList() ?? [],
      education: (json['education'] as List?) ?? [],
      experience: (json['experience'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [],
      location: json['location']?.toString(),
      experienceYears: (json['experienceYears'] as num?)?.toInt(),
      resumeUrl: json['resumeUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'profilePhotoUrl': profilePhotoUrl,
      'skills': skills,
      'education': education,
      'experience': experience,
      'location': location,
      'experienceYears': experienceYears,
      'resumeUrl': resumeUrl,
    };
  }
}

class Attendance {
  final String id;
  final String userId;
  final DateTime checkIn;
  final DateTime? checkOut;
  final double latitude;
  final double longitude;
  final String? locationName;
  final String status;

  Attendance({
    required this.id,
    required this.userId,
    required this.checkIn,
    this.checkOut,
    required this.latitude,
    required this.longitude,
    this.locationName,
    this.status = 'present',
  });

  factory Attendance.fromJson(Map<String, dynamic> json) {
    return Attendance(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? json['user_id']?.toString() ?? '',
      checkIn: DateTime.tryParse(json['checkIn']?.toString() ?? json['check_in']?.toString() ?? '') ?? DateTime.now(),
      checkOut: json['checkOut'] != null
          ? DateTime.tryParse(json['checkOut'].toString())
          : (json['check_out'] != null ? DateTime.tryParse(json['check_out'].toString()) : null),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      locationName: json['locationName']?.toString() ?? json['location_name']?.toString(),
      status: json['status']?.toString() ?? 'present',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'checkIn': checkIn.toIso8601String(),
      'checkOut': checkOut?.toIso8601String(),
      'latitude': latitude,
      'longitude': longitude,
      'locationName': locationName,
      'status': status,
    };
  }
}