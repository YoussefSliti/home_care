// core/data.models/user_model.dart
enum UserType { CLIENT, PRESTATAIRE }

class UserModel {
  final String id;
  final String email;
  final String fullName;
  final String phone;
  final UserType type;
  final DateTime createdAt;
  final String? avatarUrl;
  final String? description;
  final double? hourlyRate;
  final double? fixedRate;
  final List<String>? serviceCategories;
  final double? rating;
  final int? completedJobs;
  final String? address;
  final String? city;
  final bool? isVerified;
  final double? latitude; // NOUVEAU
  final double? longitude; // NOUVEAU

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.type,
    required this.createdAt,
    this.avatarUrl,
    this.description,
    this.hourlyRate,
    this.fixedRate,
    this.serviceCategories,
    this.rating,
    this.completedJobs,
    this.address,
    this.city,
    this.isVerified,
    this.latitude, // NOUVEAU
    this.longitude, // NOUVEAU
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email'] ?? '',
      fullName: json['full_name'] ?? '',
      phone: json['phone'] ?? '',
      type: _parseUserType(json['user_type']),
      avatarUrl: json['avatar_url'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      description: json['description'],
      hourlyRate: _parseDouble(json['hourly_rate']),
      fixedRate: _parseDouble(json['fixed_rate']),
      serviceCategories: json['service_categories'] != null
          ? List<String>.from(json['service_categories'])
          : null,
      rating: _parseDouble(json['rating']),
      completedJobs: _parseInt(json['completed_jobs']),
      address: json['address'],
      city: json['city'],
      isVerified: json['is_verified'] ?? false,
      latitude: _parseDouble(json['latitude']), // NOUVEAU
      longitude: _parseDouble(json['longitude']), // NOUVEAU
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  static UserType _parseUserType(String? typeString) {
    if (typeString == 'PRESTATAIRE') {
      return UserType.PRESTATAIRE;
    }
    return UserType.CLIENT;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'phone': phone,
      'user_type': type == UserType.PRESTATAIRE ? 'PRESTATAIRE' : 'CLIENT',
      'avatar_url': avatarUrl,
      'description': description,
      'hourly_rate': hourlyRate,
      'fixed_rate': fixedRate,
      'service_categories': serviceCategories,
      'rating': rating,
      'completed_jobs': completedJobs,
      'address': address,
      'city': city,
      'is_verified': isVerified,
      'latitude': latitude, // NOUVEAU
      'longitude': longitude, // NOUVEAU
      'created_at': createdAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? fullName,
    String? phone,
    String? description,
    double? hourlyRate,
    double? fixedRate,
    List<String>? serviceCategories,
    String? avatarUrl,
    String? address,
    String? city,
    bool? isVerified,
    double? latitude, // NOUVEAU
    double? longitude, // NOUVEAU
  }) {
    return UserModel(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      type: type,
      createdAt: createdAt,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      description: description ?? this.description,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      fixedRate: fixedRate ?? this.fixedRate,
      serviceCategories: serviceCategories ?? this.serviceCategories,
      rating: rating,
      completedJobs: completedJobs,
      address: address ?? this.address,
      city: city ?? this.city,
      isVerified: isVerified ?? this.isVerified,
      latitude: latitude ?? this.latitude, // NOUVEAU
      longitude: longitude ?? this.longitude, // NOUVEAU
    );
  }
}