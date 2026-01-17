import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

enum BookingStatus {
  PENDING,
  CONFIRMED,
  IN_PROGRESS,
  COMPLETED,
  CANCELLED,
  REJECTED
}

class BookingModel {
  final String id;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final String prestataireId;
  final String prestataireName;
  final String prestataireAvatar;
  final String serviceTitle;
  final String serviceDescription;
  final double amount;
  final DateTime bookingDate;
  final String timeSlot;
  final String address;
  final String city;
  final BookingStatus status;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final double? rating;
  final String? review;
  final bool isHourly;
  final int? hours;
  final String? cancellationReason;
  final String? notes;

  /// ---- FIX: Generate proper UUID if id is missing ----
  static final Uuid _uuid = Uuid();

  BookingModel({
    String? id,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    required this.prestataireId,
    required this.prestataireName,
    required this.prestataireAvatar,
    required this.serviceTitle,
    required this.serviceDescription,
    required this.amount,
    required this.bookingDate,
    required this.timeSlot,
    required this.address,
    required this.city,
    this.status = BookingStatus.PENDING,
    DateTime? createdAt,
    this.updatedAt,
    this.rating,
    this.review,
    this.isHourly = false,
    this.hours,
    this.cancellationReason,
    this.notes,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now();

  // ---------------------- FROM JSON ----------------------
  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'],
      clientId: json['client_id'],
      clientName: json['client_name'] ?? '',
      clientPhone: json['client_phone'] ?? '',
      prestataireId: json['prestataire_id'],
      prestataireName: json['prestataire_name'] ?? '',
      prestataireAvatar: json['prestataire_avatar'] ?? '',
      serviceTitle: json['service_title'] ?? '',
      serviceDescription: json['service_description'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      bookingDate: DateTime.parse(json['booking_date']),
      timeSlot: json['time_slot'] ?? '',
      address: json['address'] ?? '',
      city: json['city'] ?? '',
      status: _parseStatus(json['status']),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
      rating: (json['rating'] as num?)?.toDouble(),
      review: json['review'],
      isHourly: json['is_hourly'] ?? false,
      hours: json['hours'],
      cancellationReason: json['cancellation_reason'],
      notes: json['notes'],
    );
  }

  // ---------------------- STATUS PARSER ----------------------
  static BookingStatus _parseStatus(String? value) {
    switch (value) {
      case 'CONFIRMED':
        return BookingStatus.CONFIRMED;
      case 'IN_PROGRESS':
        return BookingStatus.IN_PROGRESS;
      case 'COMPLETED':
        return BookingStatus.COMPLETED;
      case 'CANCELLED':
        return BookingStatus.CANCELLED;
      case 'REJECTED':
        return BookingStatus.REJECTED;
      default:
        return BookingStatus.PENDING;
    }
  }

  // ---------------------- STATUS TEXT ----------------------
  String get statusText {
    switch (status) {
      case BookingStatus.PENDING:
        return 'En attente';
      case BookingStatus.CONFIRMED:
        return 'Confirmée';
      case BookingStatus.IN_PROGRESS:
        return 'En cours';
      case BookingStatus.COMPLETED:
        return 'Terminée';
      case BookingStatus.CANCELLED:
        return 'Annulée';
      case BookingStatus.REJECTED:
        return 'Rejetée';
    }
  }

  // ---------------------- STATUS COLOR ----------------------
  Color get statusColor {
    switch (status) {
      case BookingStatus.PENDING:
        return Colors.orange;
      case BookingStatus.CONFIRMED:
        return Colors.green;
      case BookingStatus.IN_PROGRESS:
        return Colors.blue;
      case BookingStatus.COMPLETED:
        return Colors.grey;
      case BookingStatus.CANCELLED:
      case BookingStatus.REJECTED:
        return Colors.red;
    }
  }

  // ---------------------- STATUS ICON ----------------------
  IconData get statusIcon {
    switch (status) {
      case BookingStatus.PENDING:
        return Icons.pending;
      case BookingStatus.CONFIRMED:
        return Icons.check_circle;
      case BookingStatus.IN_PROGRESS:
        return Icons.timer;
      case BookingStatus.COMPLETED:
        return Icons.done_all;
      case BookingStatus.CANCELLED:
        return Icons.cancel;
      case BookingStatus.REJECTED:
        return Icons.block;
    }
  }

  // ---------------------- PERMISSIONS ----------------------
  bool get canCancel => status == BookingStatus.PENDING || status == BookingStatus.CONFIRMED;
  bool get canRate => status == BookingStatus.COMPLETED && rating == null;
  bool get canConfirm => status == BookingStatus.PENDING;

  // ---------------------- TO JSON (Supabase-safe) ----------------------
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'client_id': clientId,
      'client_name': clientName,
      'client_phone': clientPhone,
      'prestataire_id': prestataireId,
      'prestataire_name': prestataireName,
      'prestataire_avatar': prestataireAvatar,
      'service_title': serviceTitle,
      'service_description': serviceDescription,
      'amount': amount,
      'booking_date': bookingDate.toIso8601String(),
      'time_slot': timeSlot,
      'address': address,
      'city': city,
      'status': status.toString().split('.').last,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'rating': rating,
      'review': review,
      'is_hourly': isHourly,
      'hours': hours,
      'cancellation_reason': cancellationReason,
      'notes': notes,
    };
  }

  // ---------------------- COPY WITH ----------------------
  BookingModel copyWith({
    String? id,
    String? clientId,
    String? clientName,
    String? clientPhone,
    String? prestataireId,
    String? prestataireName,
    String? prestataireAvatar,
    String? serviceTitle,
    String? serviceDescription,
    double? amount,
    DateTime? bookingDate,
    String? timeSlot,
    String? address,
    String? city,
    BookingStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? rating,
    String? review,
    bool? isHourly,
    int? hours,
    String? cancellationReason,
    String? notes,
  }) {
    return BookingModel(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      clientPhone: clientPhone ?? this.clientPhone,
      prestataireId: prestataireId ?? this.prestataireId,
      prestataireName: prestataireName ?? this.prestataireName,
      prestataireAvatar: prestataireAvatar ?? this.prestataireAvatar,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      serviceDescription: serviceDescription ?? this.serviceDescription,
      amount: amount ?? this.amount,
      bookingDate: bookingDate ?? this.bookingDate,
      timeSlot: timeSlot ?? this.timeSlot,
      address: address ?? this.address,
      city: city ?? this.city,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      isHourly: isHourly ?? this.isHourly,
      hours: hours ?? this.hours,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      notes: notes ?? this.notes,
    );
  }
}
