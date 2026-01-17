import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../data/models/message_model.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../bookings/providers/bookings_provider.dart';
import '../providers/messaging_provider.dart';
import '../providers/call_provider.dart';
import '../widgets/call_dialog.dart';

class ChatPage extends StatefulWidget {
  final String bookingId;

  const ChatPage({Key? key, required this.bookingId}) : super(key: key);

  @override
  _ChatPageState createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  BookingModel? _booking;
  bool _canSendMessage = false;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(() {
      setState(() {
        _canSendMessage = _messageController.text.trim().isNotEmpty;
      });
    });
    _loadData();
  }

  void _loadData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final messagingProvider = Provider.of<MessagingProvider>(context, listen: false);
      
      // Récupérer BookingsProvider
      final bookingsProvider = Provider.of<BookingsProvider>(context, listen: false);

      if (authProvider.user == null) {
        setState(() {
          _booking = null;
        });
        return;
      }

      // Charger le booking
      bookingsProvider.loadUserBookings(
        authProvider.user!.id,
        authProvider.user!.type == UserType.CLIENT ? 'CLIENT' : 'PRESTATAIRE',
      ).then((_) {
        final allBookings = bookingsProvider!.bookings;
        if (allBookings.isNotEmpty) {
          try {
            _booking = allBookings.firstWhere(
              (b) => b.id == widget.bookingId,
            );
          } catch (e) {
            // Si le booking n'est pas trouvé, utiliser le premier disponible
            _booking = allBookings.first;
          }
          setState(() {});

          // Charger les messages
          if (authProvider.user != null && _booking != null) {
            messagingProvider.loadMessages(widget.bookingId, authProvider.user!.id);
          }
        } else {
          setState(() {
            _booking = null;
          });
        }
      }).catchError((error) {
        print('Erreur chargement booking: $error');
        setState(() {
          _booking = null;
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final messagingProvider = Provider.of<MessagingProvider>(context);
    final isClient = authProvider.user?.type == UserType.CLIENT;

    if (_booking == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Chat')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final otherUserName = isClient
        ? _booking!.prestataireName
        : _booking!.clientName;
    final otherUserAvatar = isClient
        ? _booking!.prestataireAvatar
        : null;

    // Vérifier si la communication est autorisée
    final canCommunicate = _booking!.status == BookingStatus.CONFIRMED ||
        _booking!.status == BookingStatus.IN_PROGRESS ||
        _booking!.status == BookingStatus.COMPLETED;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF0066CC),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: otherUserAvatar != null && otherUserAvatar.isNotEmpty
                  ? NetworkImage(otherUserAvatar)
                  : null,
              child: otherUserAvatar == null || otherUserAvatar.isEmpty
                  ? Icon(Icons.person, size: 18)
                  : null,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    otherUserName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (canCommunicate)
                    Text(
                      'En ligne',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (canCommunicate) ...[
            IconButton(
              icon: Icon(Icons.phone),
              onPressed: () => _initiateCall(MessageType.VOICE_CALL),
              tooltip: 'Appel vocal',
            ),
            IconButton(
              icon: Icon(Icons.videocam),
              onPressed: () => _initiateCall(MessageType.VIDEO_CALL),
              tooltip: 'Appel vidéo',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          if (!canCommunicate) _buildCommunicationBlockedBanner(),
          Expanded(
            child: messagingProvider.isLoading
                ? Center(child: CircularProgressIndicator())
                : messagingProvider.messages.isEmpty
                    ? _buildEmptyChatState()
                    : _buildMessagesList(messagingProvider, authProvider.user!),
          ),
          if (canCommunicate) _buildMessageInput(authProvider.user!, messagingProvider),
        ],
      ),
    );
  }

  Widget _buildCommunicationBlockedBanner() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12),
      color: Colors.orange[50],
      child: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.orange[700], size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'La communication est disponible uniquement après acceptation de la demande',
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange[900],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyChatState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.chat_bubble_outline, size: 80, color: Colors.grey[300]),
          SizedBox(height: 16),
          Text(
            'Aucun message',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Commencez la conversation',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList(MessagingProvider provider, UserModel currentUser) {
    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.all(16),
      itemCount: provider.messages.length,
      itemBuilder: (context, index) {
        final message = provider.messages[index];
        final isMe = message.senderId == currentUser.id;
        
        // Scroll vers le bas après chargement
        if (index == provider.messages.length - 1) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });
        }

        return _buildMessageBubble(message, isMe);
      },
    );
  }

  Widget _buildMessageBubble(MessageModel message, bool isMe) {
    final isCall = message.type == MessageType.VOICE_CALL ||
        message.type == MessageType.VIDEO_CALL;
    final isSystem = message.type == MessageType.SYSTEM;

    if (isSystem) {
      return Center(
        child: Container(
          margin: EdgeInsets.symmetric(vertical: 8),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            message.content,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[700],
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
      );
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 8,
          left: isMe ? 60 : 0,
          right: isMe ? 0 : 60,
        ),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isMe ? Color(0xFF0066CC) : Colors.grey[200],
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: isMe ? Radius.circular(16) : Radius.circular(4),
            bottomRight: isMe ? Radius.circular(4) : Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isCall)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    message.type == MessageType.VOICE_CALL
                        ? Icons.phone
                        : Icons.videocam,
                    color: isMe ? Colors.white : Color(0xFF0066CC),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Text(
                    message.type == MessageType.VOICE_CALL
                        ? 'Appel vocal'
                        : 'Appel vidéo',
                    style: TextStyle(
                      color: isMe ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              )
            else
              Text(
                message.content,
                style: TextStyle(
                  color: isMe ? Colors.white : Colors.black87,
                  fontSize: 15,
                ),
              ),
            if (message.callDuration != null) ...[
              SizedBox(height: 4),
              Text(
                'Durée: ${_formatDuration(message.callDuration!)}',
                style: TextStyle(
                  color: isMe ? Colors.white70 : Colors.grey[600],
                  fontSize: 11,
                ),
              ),
            ],
            SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('HH:mm').format(message.createdAt),
                  style: TextStyle(
                    color: isMe ? Colors.white70 : Colors.grey[600],
                    fontSize: 11,
                  ),
                ),
                if (isMe) ...[
                  SizedBox(width: 4),
                  Icon(
                    message.isRead ? Icons.done_all : Icons.done,
                    size: 14,
                    color: message.isRead ? Colors.blue[300] : Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput(UserModel currentUser, MessagingProvider provider) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: 'Tapez un message...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: Colors.grey[300]!),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: Color(0xFF0066CC)),
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
            ),
            SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(
                color: _canSendMessage ? Color(0xFF0066CC) : Colors.grey[300],
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: Icon(Icons.send, color: Colors.white),
                onPressed: _canSendMessage && _booking != null
                    ? () => _sendMessage(currentUser, provider)
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage(UserModel currentUser, MessagingProvider provider) async {
    if (_messageController.text.trim().isEmpty || _booking == null) return;

    final receiverId = currentUser.type == UserType.CLIENT
        ? _booking!.prestataireId
        : _booking!.clientId;

    final messageText = _messageController.text.trim();
    _messageController.clear();
    setState(() {
      _canSendMessage = false;
    });

    final success = await provider.sendMessage(
      bookingId: widget.bookingId,
      senderId: currentUser.id,
      receiverId: receiverId,
      content: messageText,
    );

    if (!success) {
      // Remettre le message si l'envoi a échoué
      _messageController.text = messageText;
      setState(() {
        _canSendMessage = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'envoi du message'),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      // Scroll vers le bas après l'envoi
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }
  }

  Future<void> _initiateCall(MessageType callType) async {
    if (_booking == null) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final messagingProvider = Provider.of<MessagingProvider>(context, listen: false);
    final callProvider = Provider.of<CallProvider>(context, listen: false);
    final currentUser = authProvider.user!;
    final receiverId = currentUser.type == UserType.CLIENT
        ? _booking!.prestataireId
        : _booking!.clientId;
    final receiverName = currentUser.type == UserType.CLIENT
        ? _booking!.prestataireName
        : _booking!.clientName;

    // Envoyer la demande d'appel
    final messageId = await messagingProvider.initiateCall(
      bookingId: widget.bookingId,
      senderId: currentUser.id,
      receiverId: receiverId,
      callType: callType,
    );

    if (messageId != null && messageId.isNotEmpty) {
      // Écouter l'acceptation de l'appel
      callProvider.onCallAccepted = () {
        // L'appel a été accepté, on peut mettre à jour l'UI si nécessaire
      };

      // Afficher le dialog d'appel (en attente de réponse)
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => CallDialog(
          callType: callType,
          receiverName: receiverName,
          isIncoming: false, // Appel sortant
          messageId: messageId,
          onCallEnd: (duration) async {
            await callProvider.endCall(messageId, duration);
            messagingProvider.recordCall(
              bookingId: widget.bookingId,
              senderId: currentUser.id,
              receiverId: receiverId,
              callType: callType,
              duration: duration,
            );
          },
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'initiation de l\'appel'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}

