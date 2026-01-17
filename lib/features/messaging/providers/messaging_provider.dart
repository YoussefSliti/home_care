import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/booking_model.dart';

class MessagingProvider with ChangeNotifier {
  List<MessageModel> _messages = [];
  List<ConversationModel> _conversations = [];
  bool _isLoading = false;
  String _error = '';
  RealtimeChannel? _messagesChannel;
  RealtimeChannel? _conversationsChannel;
  String? _currentUserId;

  List<MessageModel> get messages => _messages;
  List<ConversationModel> get conversations => _conversations;
  bool get isLoading => _isLoading;
  String get error => _error;

  final SupabaseClient _supabase = Supabase.instance.client;

  // Charger les conversations pour un utilisateur
  Future<void> loadConversations(String userId) async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      // Récupérer les bookings où l'utilisateur est client ou prestataire
      final allBookingsResponse = await _supabase
          .from('bookings')
          .select()
          .or('client_id.eq.$userId,prestataire_id.eq.$userId')
          .order('updated_at', ascending: false);

      // Filtrer pour ne garder que les bookings avec statut permettant la communication
      final bookingsResponse = (allBookingsResponse as List).where((booking) {
        final status = booking['status']?.toString();
        return status == 'CONFIRMED' || status == 'IN_PROGRESS' || status == 'COMPLETED';
      }).toList();

      final conversations = <ConversationModel>[];

      for (var bookingJson in bookingsResponse) {
        final booking = BookingModel.fromJson(bookingJson);
        final otherUserId = booking.clientId == userId
            ? booking.prestataireId
            : booking.clientId;
        final otherUserName = booking.clientId == userId
            ? booking.prestataireName
            : booking.clientName;
        String? otherUserAvatar;
        if (booking.clientId == userId) {
          otherUserAvatar = booking.prestataireAvatar;
        } else {
          // Récupérer l'avatar du client depuis la table profiles
          try {
            final clientProfile = await _supabase
                .from('profiles')
                .select('avatar_url')
                .eq('id', booking.clientId)
                .single();
            otherUserAvatar = clientProfile['avatar_url'];
          } catch (e) {
            print('Erreur récupération avatar client: $e');
            otherUserAvatar = null;
          }
        }

        // Récupérer le dernier message
        final lastMessageResponse = await _supabase
            .from('messages')
            .select()
            .eq('booking_id', booking.id)
            .order('created_at', ascending: false)
            .limit(1);

        String lastMessage = 'Aucun message';
        DateTime lastMessageTime = booking.updatedAt ?? booking.createdAt;

        if (lastMessageResponse.isNotEmpty) {
          final lastMsg = MessageModel.fromJson(lastMessageResponse.first);
          lastMessage = lastMsg.type == MessageType.VOICE_CALL
              ? '📞 Appel vocal'
              : lastMsg.type == MessageType.VIDEO_CALL
                  ? '📹 Appel vidéo'
                  : lastMsg.content;
          lastMessageTime = lastMsg.createdAt;
        }

        // Compter les messages non lus
        final unreadResponse = await _supabase
            .from('messages')
            .select('id')
            .eq('booking_id', booking.id)
            .eq('receiver_id', userId)
            .eq('is_read', false);

        conversations.add(ConversationModel(
          bookingId: booking.id,
          otherUserId: otherUserId,
          otherUserName: otherUserName,
          otherUserAvatar: otherUserAvatar,
          lastMessage: lastMessage,
          lastMessageTime: lastMessageTime,
          unreadCount: unreadResponse.length,
          bookingStatus: booking.status,
        ));
      }

      _conversations = conversations;
      _currentUserId = userId;
      _isLoading = false;
      notifyListeners();

      // S'abonner aux changements de conversations (nouveaux messages)
      _subscribeToConversations(userId);
    } catch (e) {
      _error = 'Erreur lors du chargement des conversations';
      _isLoading = false;
      notifyListeners();
      print('Erreur loadConversations: $e');
    }
  }

  // S'abonner aux changements de conversations pour refresh automatique
  void _subscribeToConversations(String userId) {
    _conversationsChannel?.unsubscribe();
    
    _conversationsChannel = _supabase
        .channel('conversations_$userId')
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
            // Recharger les conversations pour mettre à jour le dernier message
            if (_currentUserId != null) {
              loadConversations(_currentUserId!);
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'sender_id',
            value: userId,
          ),
          callback: (payload) {
            // Recharger les conversations pour mettre à jour le dernier message
            if (_currentUserId != null) {
              loadConversations(_currentUserId!);
            }
          },
        )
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
            // Recharger les conversations si le statut change
            if (_currentUserId != null) {
              loadConversations(_currentUserId!);
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'bookings',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'prestataire_id',
            value: userId,
          ),
          callback: (payload) {
            // Recharger les conversations si le statut change
            if (_currentUserId != null) {
              loadConversations(_currentUserId!);
            }
          },
        )
        .subscribe();
  }

  // Charger les messages d'une conversation
  Future<void> loadMessages(String bookingId, String currentUserId) async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      final response = await _supabase
          .from('messages')
          .select()
          .eq('booking_id', bookingId)
          .order('created_at', ascending: true);

      _messages = <MessageModel>[];
      for (var json in response) {
        try {
          final message = MessageModel.fromJson(json);
          _messages.add(message);
        } catch (e) {
          print('Erreur parsing message: $e');
          // Continuer avec les autres messages
        }
      }

      // Marquer les messages comme lus
      await _markMessagesAsRead(bookingId, currentUserId);

      // S'abonner aux nouveaux messages en temps réel
      _subscribeToMessages(bookingId);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Erreur lors du chargement des messages';
      _isLoading = false;
      notifyListeners();
      print('Erreur loadMessages: $e');
    }
  }

  // Envoyer un message
  Future<bool> sendMessage({
    required String bookingId,
    required String senderId,
    required String receiverId,
    required String content,
    MessageType type = MessageType.TEXT,
  }) async {
    try {
      if (content.trim().isEmpty) {
        print('⚠️ Tentative d\'envoi d\'un message vide');
        return false;
      }

      final message = MessageModel(
        bookingId: bookingId,
        senderId: senderId,
        receiverId: receiverId,
        content: content.trim(),
        type: type,
      );

      print('📤 Envoi du message: ${message.toJson()}');

      final response = await _supabase
          .from('messages')
          .insert(message.toJson())
          .select();

      if (response.isNotEmpty) {
        final newMessage = MessageModel.fromJson(response.first);
        _messages.add(newMessage);
        notifyListeners();
        print('✅ Message envoyé avec succès');
        return true;
      } else {
        print('❌ Aucune réponse de Supabase après insertion');
        return false;
      }
    } catch (e) {
      print('❌ Erreur sendMessage: $e');
      _error = 'Erreur lors de l\'envoi: $e';
      notifyListeners();
      return false;
    }
  }

  // Initier un appel (envoie une demande d'appel)
  Future<String?> initiateCall({
    required String bookingId,
    required String senderId,
    required String receiverId,
    required MessageType callType,
  }) async {
    try {
      final content = callType == MessageType.VOICE_CALL
          ? 'Appel vocal'
          : 'Appel vidéo';

      final message = MessageModel(
        bookingId: bookingId,
        senderId: senderId,
        receiverId: receiverId,
        content: content,
        type: callType,
      );

      final response = await _supabase
          .from('messages')
          .insert(message.toJson())
          .select('id')
          .single();

      if (response != null && response['id'] != null) {
        return response['id'].toString();
      }
      return null;
    } catch (e) {
      print('Erreur initiateCall: $e');
      return null;
    }
  }

  // Enregistrer un appel (après acceptation et fin de l'appel)
  Future<bool> recordCall({
    required String bookingId,
    required String senderId,
    required String receiverId,
    required MessageType callType,
    required int duration,
  }) async {
    try {
      final content = callType == MessageType.VOICE_CALL
          ? 'Appel vocal'
          : 'Appel vidéo';

      final message = MessageModel(
        bookingId: bookingId,
        senderId: senderId,
        receiverId: receiverId,
        content: content,
        type: callType,
        callDuration: duration,
      );

      await _supabase.from('messages').insert(message.toJson());
      return true;
    } catch (e) {
      print('Erreur recordCall: $e');
      return false;
    }
  }

  // Marquer les messages comme lus
  Future<void> _markMessagesAsRead(String bookingId, String userId) async {
    try {
      await _supabase
          .from('messages')
          .update({'is_read': true})
          .eq('booking_id', bookingId)
          .eq('receiver_id', userId)
          .eq('is_read', false);
    } catch (e) {
      print('Erreur markMessagesAsRead: $e');
    }
  }

  // S'abonner aux nouveaux messages en temps réel
  void _subscribeToMessages(String bookingId) {
    _messagesChannel?.unsubscribe();
    
    _messagesChannel = _supabase
        .channel('messages_$bookingId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'booking_id',
            value: bookingId,
          ),
          callback: (payload) {
            try {
              final newMessage = MessageModel.fromJson(payload.newRecord);
              _messages.add(newMessage);
              notifyListeners();
            } catch (e) {
              print('Erreur parsing nouveau message: $e');
            }
          },
        )
        .subscribe();
  }

  void dispose() {
    _messagesChannel?.unsubscribe();
    _conversationsChannel?.unsubscribe();
    super.dispose();
  }

  void clearError() {
    _error = '';
    notifyListeners();
  }
}

