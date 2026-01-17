import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/notification_service.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/booking_model.dart';

class NotificationsProvider with ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isInitialized = false;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isInitialized => _isInitialized;

  // Callbacks pour les événements
  Function(MessageModel)? onNewMessage;
  Function(BookingModel)? onNewBooking;
  Function(Map<String, dynamic>)? onIncomingCall;

  // Initialiser les notifications
  void initialize(String userId) {
    if (_isInitialized) return;

    _notificationService.onNotificationReceived = (notification) {
      _addNotification(notification);
    };

    _notificationService.onNewMessage = (message) {
      onNewMessage?.call(message);
    };

    _notificationService.onNewBooking = (booking) {
      onNewBooking?.call(booking);
    };

    _notificationService.onIncomingCall = (callData) {
      onIncomingCall?.call(callData);
    };

    _notificationService.initializeNotifications(userId);
    _loadNotifications(userId);
    _isInitialized = true;
  }

  // Charger les notifications depuis la base de données
  Future<void> _loadNotifications(String userId) async {
    try {
      // Pour l'instant, on charge depuis les messages et bookings
      // Vous pouvez créer une table notifications dédiée si nécessaire
      final response = await _supabase
          .from('messages')
          .select()
          .eq('receiver_id', userId)
          .eq('is_read', false)
          .order('created_at', ascending: false)
          .limit(50);

      _notifications = [];
      for (var json in response) {
        try {
          final message = MessageModel.fromJson(json);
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
            isRead: message.isRead,
          );
          _notifications.add(notification);
        } catch (e) {
          print('Erreur parsing notification: $e');
        }
      }

      _updateUnreadCount();
      notifyListeners();
    } catch (e) {
      print('Erreur chargement notifications: $e');
    }
  }

  // Ajouter une notification
  void _addNotification(NotificationModel notification) {
    _notifications.insert(0, notification);
    _updateUnreadCount();
    notifyListeners();
  }

  // Mettre à jour le compteur de non lus
  void _updateUnreadCount() {
    _unreadCount = _notifications.where((n) => !n.isRead).length;
  }

  // Marquer une notification comme lue
  Future<void> markAsRead(String notificationId) async {
    try {
      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = NotificationModel(
          id: _notifications[index].id,
          type: _notifications[index].type,
          title: _notifications[index].title,
          body: _notifications[index].body,
          createdAt: _notifications[index].createdAt,
          bookingId: _notifications[index].bookingId,
          messageId: _notifications[index].messageId,
          senderId: _notifications[index].senderId,
          isRead: true,
        );

        // Mettre à jour dans la base de données si c'est un message
        if (_notifications[index].messageId != null) {
          await _supabase
              .from('messages')
              .update({'is_read': true})
              .eq('id', _notifications[index].messageId!);
        }

        _updateUnreadCount();
        notifyListeners();
      }
    } catch (e) {
      print('Erreur marquer notification comme lue: $e');
    }
  }

  // Marquer toutes les notifications comme lues
  Future<void> markAllAsRead() async {
    try {
      for (var notification in _notifications) {
        if (!notification.isRead && notification.messageId != null) {
          await _supabase
              .from('messages')
              .update({'is_read': true})
              .eq('id', notification.messageId!);
        }
      }

      _notifications = _notifications.map((n) => NotificationModel(
        id: n.id,
        type: n.type,
        title: n.title,
        body: n.body,
        createdAt: n.createdAt,
        bookingId: n.bookingId,
        messageId: n.messageId,
        senderId: n.senderId,
        isRead: true,
      )).toList();

      _updateUnreadCount();
      notifyListeners();
    } catch (e) {
      print('Erreur marquer toutes notifications comme lues: $e');
    }
  }

  // Supprimer une notification
  void removeNotification(String notificationId) {
    _notifications.removeWhere((n) => n.id == notificationId);
    _updateUnreadCount();
    notifyListeners();
  }

  // Nettoyer
  void dispose() {
    _notificationService.dispose();
    super.dispose();
  }
}

