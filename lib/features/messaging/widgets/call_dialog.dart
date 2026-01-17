import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/models/message_model.dart';
import '../providers/call_provider.dart' show CallProvider, CallStatus;

class CallDialog extends StatefulWidget {
  final MessageType callType;
  final String receiverName;
  final Function(int duration) onCallEnd;
  final bool isIncoming; // true pour appel entrant, false pour appel sortant
  final String? messageId; // ID du message d'appel pour synchronisation

  const CallDialog({
    Key? key,
    required this.callType,
    required this.receiverName,
    required this.onCallEnd,
    this.isIncoming = false,
    this.messageId,
  }) : super(key: key);

  @override
  _CallDialogState createState() => _CallDialogState();
}

class _CallDialogState extends State<CallDialog> {
  Timer? _timer;
  int _duration = 0;
  bool _isConnected = false;
  bool _isMuted = false;
  bool _isVideoEnabled = true;

  @override
  void initState() {
    super.initState();
    _startCall();
    _listenToCallStatus();
  }

  void _listenToCallStatus() {
    if (widget.messageId == null) return;
    
    final callProvider = Provider.of<CallProvider>(context, listen: false);
    
    // Écouter les changements de statut de l'appel
    callProvider.onCallAccepted = () {
      if (mounted && widget.isIncoming) {
        setState(() {
          _isConnected = true;
        });
        _startTimer();
      }
    };
    
    callProvider.onCallRejected = () {
      if (mounted && !widget.isIncoming) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Appel refusé'),
            backgroundColor: Colors.red,
          ),
        );
      }
    };
    
    callProvider.onCallEnded = () {
      if (mounted) {
        _endCall();
      }
    };
  }

  void _startCall() {
    if (widget.isIncoming) {
      // Pour les appels entrants, on attend l'acceptation
      // La connexion sera établie après acceptation via CallProvider
      return;
    }
    
    // Pour les appels sortants, attendre l'acceptation
    // Vérifier le statut actuel de l'appel
    if (widget.messageId != null) {
      final callProvider = Provider.of<CallProvider>(context, listen: false);
      final callState = callProvider.currentCall;
      
      if (callState != null && callState.status == CallStatus.ACCEPTED) {
        // L'appel a déjà été accepté
        setState(() {
          _isConnected = true;
        });
        _startTimer();
      } else {
        // Attendre l'acceptation
        // Simuler la connexion après acceptation (sera géré par CallProvider)
        Future.delayed(Duration(seconds: 2), () {
          if (mounted) {
            final currentCallState = callProvider.currentCall;
            if (currentCallState != null && currentCallState.status == CallStatus.ACCEPTED) {
              setState(() {
                _isConnected = true;
              });
              _startTimer();
            }
          }
        });
      }
    }
  }

  void acceptCall() {
    if (mounted) {
      setState(() {
        _isConnected = true;
      });
      _startTimer();
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _duration++;
        });
      }
    });
  }

  void _endCall() {
    _timer?.cancel();
    widget.onCallEnd(_duration);
    Navigator.of(context).pop();
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF1a1a2e),
                Color(0xFF16213e),
                Color(0xFF0f3460),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // En-tête avec informations
                Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        _isConnected ? 'En communication' : 'Appel en cours...',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        _formatDuration(_duration),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),

                // Avatar et nom
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.1),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 3,
                            ),
                          ),
                          child: Icon(
                            Icons.person,
                            size: 80,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 24),
                        Text(
                          widget.receiverName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        if (widget.isIncoming && !_isConnected)
                          Text(
                            'Appel entrant...',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          )
                        else if (!_isConnected)
                          Text(
                            'Connexion...',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 16,
                            ),
                          )
                        else
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                widget.callType == MessageType.VOICE_CALL
                                    ? 'Appel vocal'
                                    : 'Appel vidéo',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),

                // Contrôles
                Padding(
                  padding: EdgeInsets.all(32),
                  child: widget.isIncoming && !_isConnected
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Refuser
                            _buildControlButton(
                              icon: Icons.call_end,
                              label: 'Refuser',
                              onPressed: _endCall,
                              color: Colors.white,
                              backgroundColor: Colors.red,
                              size: 64,
                            ),
                            // Accepter
                            _buildControlButton(
                              icon: Icons.call,
                              label: 'Accepter',
                              onPressed: acceptCall,
                              color: Colors.white,
                              backgroundColor: Colors.green,
                              size: 64,
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Mute
                            _buildControlButton(
                              icon: _isMuted ? Icons.mic_off : Icons.mic,
                              label: 'Muet',
                              onPressed: () {
                                setState(() {
                                  _isMuted = !_isMuted;
                                });
                              },
                              color: _isMuted ? Colors.red : Colors.white,
                              backgroundColor: Colors.white.withOpacity(0.2),
                            ),

                            // End call
                            _buildControlButton(
                              icon: Icons.call_end,
                              label: 'Raccrocher',
                              onPressed: _endCall,
                              color: Colors.white,
                              backgroundColor: Colors.red,
                              size: 64,
                            ),

                            // Video toggle (seulement pour appels vidéo)
                            if (widget.callType == MessageType.VIDEO_CALL)
                              _buildControlButton(
                                icon: _isVideoEnabled
                                    ? Icons.videocam
                                    : Icons.videocam_off,
                                label: 'Vidéo',
                                onPressed: () {
                                  setState(() {
                                    _isVideoEnabled = !_isVideoEnabled;
                                  });
                                },
                                color: _isVideoEnabled ? Colors.white : Colors.red,
                                backgroundColor: Colors.white.withOpacity(0.2),
                              ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required Color color,
    required Color backgroundColor,
    double size = 56,
  }) {
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(icon, color: color),
            onPressed: onPressed,
            iconSize: size * 0.5,
          ),
        ),
        SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

