import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models/message_model.dart';
import '../../data/models/booking_model.dart';

enum NotificationType {
  NEW_MESSAGE,
  NEW_BOOKING_REQUEST,
  BOOKING_ACCEPTED,
  BOOKING_REJECTED,
  INCOMING_CALL,
}

class NotificationModel {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? bookingId;
  final String? messageId;
  final String? senderId;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.bookingId,
    this.messageId,
    this.senderId,
    this.isRead = false,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? '',
      type: _parseNotificationType(json['type']),
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      bookingId: json['booking_id'],
      messageId: json['message_id'],
      senderId: json['sender_id'],
      isRead: json['is_read'] ?? false,
    );
  }

  static NotificationType _parseNotificationType(String? type) {
    switch (type) {
      case 'NEW_MESSAGE':
        return NotificationType.NEW_MESSAGE;
      case 'NEW_BOOKING_REQUEST':
        return NotificationType.NEW_BOOKING_REQUEST;
      case 'BOOKING_ACCEPTED':
        return NotificationType.BOOKING_ACCEPTED;
      case 'BOOKING_REJECTED':
        return NotificationType.BOOKING_REJECTED;
      case 'INCOMING_CALL':
        return NotificationType.INCOMING_CALL;
      default:
        return NotificationType.NEW_MESSAGE;
    }
  }
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _notificationsChannel;
  RealtimeChannel? _messagesChannel;
  RealtimeChannel? _bookingsChannel;
  RealtimeChannel? _callsChannel;

  Function(NotificationModel)? onNotificationReceived;
  Function(MessageModel)? onNewMessage;
  Function(BookingModel)? onNewBooking;
  Function(Map<String, dynamic>)? onIncomingCall;

  // Initialiser les abonnements
  void initializeNotifications(String userId) {
    _subscribeToMessages(userId);
    _subscribeToBookings(userId);
    _subscribeToCalls(userId);
  }

  // S'abonner aux nouveaux messages
  void _subscribeToMessages(String userId) {
    _messagesChannel?.unsubscribe();
    
    _messagesChannel = _supabase
        .channel('user_messages_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_id',
            value: userId,
          ),
          callback: (payload) {
            try {
              final message = MessageModel.fromJson(payload.newRecord);
              
              // Créer une notification
              final notification = NotificationModel(
                id: message.id,
                type: message.type == MessageType.VOICE_CALL || message.type == MessageType.VIDEO_CALL
                    ? NotificationType.INCOMING_CALL
                    : NotificationType.NEW_MESSAGE,
                title: message.type == MessageType.VOICE_CALL
                    ? 'Appel vocal'
                    : message.type == MessageType.VIDEO_CALL
                        ? 'Appel vidéo'
                        : 'Nouveau message',
                body: message.type == MessageType.TEXT
                    ? message.content
                    : message.type == MessageType.VOICE_CALL
                        ? 'Appel vocal entrant'
                        : 'Appel vidéo entrant',
                createdAt: message.createdAt,
                bookingId: message.bookingId,
                messageId: message.id,
                senderId: message.senderId,
              );

              onNotificationReceived?.call(notification);
              onNewMessage?.call(message);
            } catch (e) {
              print('Erreur parsing nouveau message: $e');
            }
          },
        )
        .subscribe();
  }

  // S'abonner aux nouvelles demandes de réservation
  void _subscribeToBookings(String userId) {
    _bookingsChannel?.unsubscribe();
    
    _bookingsChannel = _supabase
        .channel('user_bookings_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'bookings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'prestataire_id',
            value: userId,
          ),
          callback: (payload) {
            try {
              final booking = BookingModel.fromJson(payload.newRecord);
              
              final notification = NotificationModel(
                id: booking.id,
                type: NotificationType.NEW_BOOKING_REQUEST,
                title: 'Nouvelle demande de réservation',
                body: 'Vous avez reçu une nouvelle demande de ${booking.clientName}',
                createdAt: booking.createdAt,
                bookingId: booking.id,
                senderId: booking.clientId,
              );

              onNotificationReceived?.call(notification);
              onNewBooking?.call(booking);
            } catch (e) {
              print('Erreur parsing nouvelle réservation: $e');
            }
          },
        )
        .subscribe();

    // S'abonner aux changements de statut
    _supabase
        .channel('user_booking_status_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'bookings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'client_id',
            value: userId,
          ),
          callback: (payload) {
            try {
              final booking = BookingModel.fromJson(payload.newRecord);
              final oldStatus = payload.oldRecord['status']?.toString();
              
              if (oldStatus == 'PENDING' && booking.status == BookingStatus.CONFIRMED) {
                final notification = NotificationModel(
                  id: '${booking.id}_accepted',
                  type: NotificationType.BOOKING_ACCEPTED,
                  title: 'Demande acceptée',
                  body: 'Votre demande a été acceptée par ${booking.prestataireName}',
                  createdAt: DateTime.now(),
                  bookingId: booking.id,
                  senderId: booking.prestataireId,
                );
                onNotificationReceived?.call(notification);
              } else if (oldStatus == 'PENDING' && booking.status == BookingStatus.REJECTED) {
                final notification = NotificationModel(
                  id: '${booking.id}_rejected',
                  type: NotificationType.BOOKING_REJECTED,
                  title: 'Demande refusée',
                  body: 'Votre demande a été refusée par ${booking.prestataireName}',
                  createdAt: DateTime.now(),
                  bookingId: booking.id,
                  senderId: booking.prestataireId,
                );
                onNotificationReceived?.call(notification);
              }
            } catch (e) {
              print('Erreur parsing changement statut réservation: $e');
            }
          },
        )
        .subscribe();
  }

  // S'abonner aux appels entrants
  void _subscribeToCalls(String userId) {
    _callsChannel?.unsubscribe();
    
    _callsChannel = _supabase
        .channel('user_calls_$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_id',
            value: userId,
          ),
          callback: (payload) {
            try {
              final message = MessageModel.fromJson(payload.newRecord);
              
              if (message.type == MessageType.VOICE_CALL || message.type == MessageType.VIDEO_CALL) {
                onIncomingCall?.call({
                  'messageId': message.id,
                  'bookingId': message.bookingId,
                  'senderId': message.senderId,
                  'callType': message.type == MessageType.VOICE_CALL ? 'VOICE_CALL' : 'VIDEO_CALL',
                });
              }
            } catch (e) {
              print('Erreur parsing appel entrant: $e');
            }
          },
        )
        .subscribe();
  }

  // Nettoyer les abonnements
  void dispose() {
    _messagesChannel?.unsubscribe();
    _bookingsChannel?.unsubscribe();
    _callsChannel?.unsubscribe();
    _notificationsChannel?.unsubscribe();
  }
}

