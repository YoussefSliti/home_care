import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/notifications/providers/notifications_provider.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/messaging/widgets/incoming_call_dialog.dart';
import '../../features/messaging/widgets/call_dialog.dart';
import '../../data/models/message_model.dart';
import '../../data/models/user_model.dart';
import '../../features/messaging/providers/messaging_provider.dart';
import '../../features/messaging/providers/call_provider.dart';
import '../../features/bookings/providers/bookings_provider.dart';

class NotificationHandler extends StatefulWidget {
  final Widget child;

  const NotificationHandler({Key? key, required this.child}) : super(key: key);

  @override
  _NotificationHandlerState createState() => _NotificationHandlerState();
}

class _NotificationHandlerState extends State<NotificationHandler> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeNotifications();
    });
  }

  void _initializeNotifications() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final notificationsProvider = Provider.of<NotificationsProvider>(context, listen: false);
    final callProvider = Provider.of<CallProvider>(context, listen: false);

    if (authProvider.user != null) {
      if (!notificationsProvider.isInitialized) {
        notificationsProvider.initialize(authProvider.user!.id);
      }
      
      // Initialiser le CallProvider
      callProvider.initialize(authProvider.user!.id);

      // Gérer les nouveaux messages
      notificationsProvider.onNewMessage = (message) {
        _handleNewMessage(message);
      };

      // Gérer les nouvelles demandes
      notificationsProvider.onNewBooking = (booking) {
        _handleNewBooking(booking);
      };

      // Gérer les appels entrants via CallProvider
      callProvider.onIncomingCall = (messageId, callType) {
        _handleIncomingCallFromProvider(messageId, callType);
      };
      
      // Gérer les appels entrants via NotificationService (fallback)
      notificationsProvider.onIncomingCall = (callData) {
        _handleIncomingCall(callData);
      };
    }
  }

  void _handleIncomingCallFromProvider(String messageId, MessageType callType) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final bookingsProvider = Provider.of<BookingsProvider>(context, listen: false);
    final callProvider = Provider.of<CallProvider>(context, listen: false);

    // Récupérer les informations de l'appel depuis le message
    final callState = callProvider.currentCall;
    if (callState == null) return;

    final bookingId = callState.bookingId;
    final senderId = callState.senderId;

    // Charger le booking pour obtenir le nom de l'appelant
    bookingsProvider.loadUserBookings(
      authProvider.user!.id,
      authProvider.user!.type == UserType.CLIENT ? 'CLIENT' : 'PRESTATAIRE',
    ).then((_) {
      final bookings = bookingsProvider.bookings;
      if (bookings.isEmpty) return;
      
      final booking = bookings.firstWhere(
        (b) => b.id == bookingId,
        orElse: () => bookings.first,
      );

      final callerName = authProvider.user!.type == UserType.CLIENT
          ? booking.prestataireName
          : booking.clientName;
      final callerAvatar = authProvider.user!.type == UserType.CLIENT
          ? booking.prestataireAvatar
          : null;

      // Afficher le dialog d'appel entrant
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => IncomingCallDialog(
          callType: callType,
          callerName: callerName,
          callerAvatar: callerAvatar,
          messageId: messageId,
          onAccept: () async {
            Navigator.of(context).pop();
            await callProvider.acceptCall(messageId);
            
            // Ouvrir le dialog d'appel actif
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => CallDialog(
                callType: callType,
                receiverName: callerName,
                isIncoming: true,
                messageId: messageId,
                onCallEnd: (duration) async {
                  await callProvider.endCall(messageId, duration);
                },
              ),
            );
          },
          onReject: () async {
            Navigator.of(context).pop();
            await callProvider.rejectCall(messageId);
          },
        ),
      );
    });
  }

  void _handleNewMessage(MessageModel message) {
    // Afficher une notification snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.message, color: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Nouveau message',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    message.content.length > 50
                        ? '${message.content.substring(0, 50)}...'
                        : message.content,
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Color(0xFF0066CC),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _handleNewBooking(booking) {
    // Afficher une notification pour nouvelle demande
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.notifications, color: Colors.white),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Nouvelle demande',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Vous avez reçu une nouvelle demande de réservation',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Voir',
          textColor: Colors.white,
          onPressed: () {
            // Naviguer vers les demandes
            // Vous pouvez ajouter la navigation ici
          },
        ),
      ),
    );
  }

  void _handleIncomingCall(Map<String, dynamic> callData) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final messagingProvider = Provider.of<MessagingProvider>(context, listen: false);
    final bookingsProvider = Provider.of<BookingsProvider>(context, listen: false);
    final callProvider = Provider.of<CallProvider>(context, listen: false);

    // Récupérer les informations de l'appelant
    final bookingId = callData['bookingId'] as String;
    final senderId = callData['senderId'] as String;
    final messageId = callData['messageId'] as String? ?? '';
    final callType = callData['callType'] == 'VOICE_CALL'
        ? MessageType.VOICE_CALL
        : MessageType.VIDEO_CALL;

    // Charger le booking pour obtenir le nom de l'appelant
    bookingsProvider.loadUserBookings(
      authProvider.user!.id,
      authProvider.user!.type == UserType.CLIENT ? 'CLIENT' : 'PRESTATAIRE',
    ).then((_) {
      final bookings = bookingsProvider.bookings;
      if (bookings.isEmpty) return;
      
      final booking = bookings.firstWhere(
        (b) => b.id == bookingId,
        orElse: () => bookings.first,
      );

      final callerName = authProvider.user!.type == UserType.CLIENT
          ? booking.prestataireName
          : booking.clientName;
      final callerAvatar = authProvider.user!.type == UserType.CLIENT
          ? booking.prestataireAvatar
          : null;

      // Afficher le dialog d'appel entrant
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => IncomingCallDialog(
          callType: callType,
          callerName: callerName,
          callerAvatar: callerAvatar,
          messageId: messageId,
          onAccept: () async {
            Navigator.of(context).pop(); // Fermer le dialog d'appel entrant
            
            // Accepter l'appel dans la base de données
            await callProvider.acceptCall(messageId);
            
            // Ouvrir le dialog d'appel actif
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => CallDialog(
                callType: callType,
                receiverName: callerName,
                isIncoming: true,
                messageId: messageId,
                onCallEnd: (duration) async {
                  await callProvider.endCall(messageId, duration);
                  messagingProvider.recordCall(
                    bookingId: bookingId,
                    senderId: senderId,
                    receiverId: authProvider.user!.id,
                    callType: callType,
                    duration: duration,
                  );
                },
              ),
            );
          },
          onReject: () async {
            Navigator.of(context).pop();
            // Refuser l'appel dans la base de données
            await callProvider.rejectCall(messageId);
          },
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

