import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/message_model.dart';

enum CallStatus {
  RINGING,    // Appel en cours
  ACCEPTED,   // Appel accepté
  REJECTED,   // Appel refusé
  ENDED,      // Appel terminé
}

class CallState {
  final String callId;
  final String bookingId;
  final String senderId;
  final String receiverId;
  final MessageType callType;
  final CallStatus status;
  final DateTime createdAt;

  CallState({
    required this.callId,
    required this.bookingId,
    required this.senderId,
    required this.receiverId,
    required this.callType,
    required this.status,
    required this.createdAt,
  });

  factory CallState.fromJson(Map<String, dynamic> json) {
    return CallState(
      callId: json['call_id'] ?? json['id'] ?? '',
      bookingId: json['booking_id'] ?? '',
      senderId: json['sender_id'] ?? '',
      receiverId: json['receiver_id'] ?? '',
      callType: json['type'] == 'VOICE_CALL' 
          ? MessageType.VOICE_CALL 
          : MessageType.VIDEO_CALL,
      status: _parseStatus(json['status']),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }

  static CallStatus _parseStatus(String? status) {
    switch (status) {
      case 'ACCEPTED':
        return CallStatus.ACCEPTED;
      case 'REJECTED':
        return CallStatus.REJECTED;
      case 'ENDED':
        return CallStatus.ENDED;
      default:
        return CallStatus.RINGING;
    }
  }
}

class CallProvider with ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _callChannel;
  
  CallState? _currentCall;
  String? _currentUserId;
  
  CallState? get currentCall => _currentCall;
  
  Function(CallState)? onCallStateChanged;
  Function(String, MessageType)? onIncomingCall;
  Function()? onCallAccepted;
  Function()? onCallRejected;
  Function()? onCallEnded;

  // Initialiser les abonnements pour les appels
  void initialize(String userId) {
    _currentUserId = userId;
    _subscribeToCalls(userId);
  }

  // Gérer les changements de statut d'appel
  void _handleCallStatusUpdate(PostgresChangePayload payload) {
    try {
      final message = payload.newRecord;
      final type = message['type']?.toString();
      
      if (type == 'VOICE_CALL' || type == 'VIDEO_CALL') {
        final oldStatus = payload.oldRecord['content']?.toString();
        final newStatus = message['content']?.toString();
        
        // Vérifier si le statut a changé
        if (oldStatus != newStatus) {
          if (newStatus == 'ACCEPTED') {
            _currentCall = CallState(
              callId: message['id']?.toString() ?? '',
              bookingId: message['booking_id']?.toString() ?? '',
              senderId: message['sender_id']?.toString() ?? '',
              receiverId: message['receiver_id']?.toString() ?? '',
              callType: type == 'VOICE_CALL' 
                  ? MessageType.VOICE_CALL 
                  : MessageType.VIDEO_CALL,
              status: CallStatus.ACCEPTED,
              createdAt: message['created_at'] != null
                  ? DateTime.parse(message['created_at'])
                  : DateTime.now(),
            );
            onCallAccepted?.call();
            notifyListeners();
          } else if (newStatus == 'REJECTED') {
            onCallRejected?.call();
            _currentCall = null;
            notifyListeners();
          } else if (newStatus == 'ENDED') {
            onCallEnded?.call();
            _currentCall = null;
            notifyListeners();
          }
        }
      }
    } catch (e) {
      print('Erreur parsing changement appel: $e');
    }
  }

  // S'abonner aux changements d'appels
  void _subscribeToCalls(String userId) {
    _callChannel?.unsubscribe();
    
    _callChannel = _supabase
        .channel('calls_$userId')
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
              final message = payload.newRecord;
              final type = message['type']?.toString();
              
              if (type == 'VOICE_CALL' || type == 'VIDEO_CALL') {
                final callType = type == 'VOICE_CALL' 
                    ? MessageType.VOICE_CALL 
                    : MessageType.VIDEO_CALL;
                
                final callState = CallState(
                  callId: message['id']?.toString() ?? '',
                  bookingId: message['booking_id']?.toString() ?? '',
                  senderId: message['sender_id']?.toString() ?? '',
                  receiverId: message['receiver_id']?.toString() ?? '',
                  callType: callType,
                  status: CallStatus.RINGING,
                  createdAt: message['created_at'] != null
                      ? DateTime.parse(message['created_at'])
                      : DateTime.now(),
                );
                
                _currentCall = callState;
                onIncomingCall?.call(callState.callId, callType);
                notifyListeners();
              }
            } catch (e) {
              print('Erreur parsing appel entrant: $e');
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'sender_id',
            value: userId,
          ),
          callback: (payload) {
            _handleCallStatusUpdate(payload);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_id',
            value: userId,
          ),
          callback: (payload) {
            _handleCallStatusUpdate(payload);
          },
        )
        .subscribe();
  }

  // Accepter un appel
  Future<bool> acceptCall(String messageId) async {
    try {
      await _supabase
          .from('messages')
          .update({
            'content': 'ACCEPTED',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', messageId);
      
      if (_currentCall != null) {
        _currentCall = CallState(
          callId: _currentCall!.callId,
          bookingId: _currentCall!.bookingId,
          senderId: _currentCall!.senderId,
          receiverId: _currentCall!.receiverId,
          callType: _currentCall!.callType,
          status: CallStatus.ACCEPTED,
          createdAt: _currentCall!.createdAt,
        );
        notifyListeners();
      }
      
      return true;
    } catch (e) {
      print('Erreur acceptCall: $e');
      return false;
    }
  }

  // Refuser un appel
  Future<bool> rejectCall(String messageId) async {
    try {
      await _supabase
          .from('messages')
          .update({
            'content': 'REJECTED',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', messageId);
      
      _currentCall = null;
      notifyListeners();
      return true;
    } catch (e) {
      print('Erreur rejectCall: $e');
      return false;
    }
  }

  // Terminer un appel
  Future<bool> endCall(String messageId, int duration) async {
    try {
      await _supabase
          .from('messages')
          .update({
            'content': 'ENDED',
            'call_duration': duration,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', messageId);
      
      _currentCall = null;
      notifyListeners();
      return true;
    } catch (e) {
      print('Erreur endCall: $e');
      return false;
    }
  }

  void dispose() {
    _callChannel?.unsubscribe();
    super.dispose();
  }
}

