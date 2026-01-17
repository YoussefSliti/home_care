import 'package:uuid/uuid.dart';
import 'booking_model.dart' show BookingStatus;

enum MessageType {
  TEXT,
  VOICE_CALL,
  VIDEO_CALL,
  SYSTEM,
}

class MessageModel {
  final String id;
  final String bookingId;
  final String senderId;
  final String receiverId;
  final String content;
  final MessageType type;
  final DateTime createdAt;
  final bool isRead;
  final int? callDuration; // en secondes pour les appels

  static final Uuid _uuid = Uuid();

  MessageModel({
    String? id,
    required this.bookingId,
    required this.senderId,
    required this.receiverId,
    required this.content,
    this.type = MessageType.TEXT,
    DateTime? createdAt,
    this.isRead = false,
    this.callDuration,
  })  : id = id ?? _uuid.v4(),
        createdAt = createdAt ?? DateTime.now();

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id']?.toString() ?? '',
      bookingId: json['booking_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      receiverId: json['receiver_id']?.toString() ?? '',
      content: json['content'] ?? '',
      type: _parseMessageType(json['type']),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      isRead: json['is_read'] ?? false,
      callDuration: json['call_duration'],
    );
  }

  static MessageType _parseMessageType(String? type) {
    switch (type) {
      case 'VOICE_CALL':
        return MessageType.VOICE_CALL;
      case 'VIDEO_CALL':
        return MessageType.VIDEO_CALL;
      case 'SYSTEM':
        return MessageType.SYSTEM;
      default:
        return MessageType.TEXT;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'booking_id': bookingId,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'content': content,
      'type': _messageTypeToString(type),
      'created_at': createdAt.toIso8601String(),
      'is_read': isRead,
      'call_duration': callDuration,
    };
  }

  String _messageTypeToString(MessageType type) {
    switch (type) {
      case MessageType.VOICE_CALL:
        return 'VOICE_CALL';
      case MessageType.VIDEO_CALL:
        return 'VIDEO_CALL';
      case MessageType.SYSTEM:
        return 'SYSTEM';
      default:
        return 'TEXT';
    }
  }

  MessageModel copyWith({
    String? id,
    String? bookingId,
    String? senderId,
    String? receiverId,
    String? content,
    MessageType? type,
    DateTime? createdAt,
    bool? isRead,
    int? callDuration,
  }) {
    return MessageModel(
      id: id ?? this.id,
      bookingId: bookingId ?? this.bookingId,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      content: content ?? this.content,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      callDuration: callDuration ?? this.callDuration,
    );
  }
}

class ConversationModel {
  final String bookingId;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;
  final String lastMessage;
  final DateTime lastMessageTime;
  final int unreadCount;
  final BookingStatus bookingStatus;

  ConversationModel({
    required this.bookingId,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
    required this.lastMessage,
    required this.lastMessageTime,
    this.unreadCount = 0,
    required this.bookingStatus,
  });
}

