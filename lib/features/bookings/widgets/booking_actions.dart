import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../data/models/booking_model.dart';
import '../providers/bookings_provider.dart';

class BookingActions extends StatelessWidget {
  final BookingModel booking;
  final bool isClient;

  const BookingActions({
    Key? key,
    required this.booking,
    required this.isClient,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bookingsProvider = Provider.of<BookingsProvider>(context, listen: false);

    return Row(
      children: [
        if (isClient) _buildClientActions(context, bookingsProvider),
        if (!isClient) _buildPrestataireActions(context, bookingsProvider),
      ],
    );
  }

  Widget _buildClientActions(BuildContext context, BookingsProvider provider) {
    return Expanded(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (booking.canCancel)
            OutlinedButton(
              onPressed: () => _showCancelDialog(context, provider),
              child: Text('Annuler'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: BorderSide(color: Colors.red),
              ),
            ),
          if (booking.canRate)
            ElevatedButton(
              onPressed: () => _showRatingDialog(context, provider),
              child: Text('Noter'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF0066CC),
              ),
            ),
          OutlinedButton(
            onPressed: () => _showDetailsDialog(context),
            child: Text('Détails'),
          ),
        ],
      ),
    );
  }

  Widget _buildPrestataireActions(BuildContext context, BookingsProvider provider) {
    return Expanded(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (booking.canConfirm)
            ElevatedButton(
              onPressed: () => _confirmBooking(context, provider),
              child: Text('Accepter'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
              ),
            ),
          if (booking.canConfirm)
            OutlinedButton(
              onPressed: () => _rejectBooking(context, provider),
              child: Text('Refuser'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: BorderSide(color: Colors.red),
              ),
            ),
          if (booking.status == BookingStatus.CONFIRMED)
            ElevatedButton(
              onPressed: () => _startBooking(context, provider),
              child: Text('Commencer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
              ),
            ),
          if (booking.status == BookingStatus.IN_PROGRESS)
            ElevatedButton(
              onPressed: () => _completeBooking(context, provider),
              child: Text('Terminer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF00C897),
              ),
            ),
          OutlinedButton(
            onPressed: () => _showDetailsDialog(context),
            child: Text('Détails'),
          ),
        ],
      ),
    );
  }

  void _showCancelDialog(BuildContext context, BookingsProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Annuler la réservation'),
        content: Text('Êtes-vous sûr de vouloir annuler cette réservation ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Non'),
          ),
          ElevatedButton(
            onPressed: () {
              provider.cancelBooking(booking.id, 'Annulé par le client', 'CLIENT');
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Réservation annulée')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Oui, annuler'),
          ),
        ],
      ),
    );
  }

  void _showRatingDialog(BuildContext context, BookingsProvider provider) {
    double rating = 0;
    String review = '';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text('Noter le service'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Comment était votre expérience avec ${booking.prestataireName} ?'),
                SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(
                        index < rating ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                        size: 32,
                      ),
                      onPressed: () => setState(() => rating = index + 1.0),
                    );
                  }),
                ),
                SizedBox(height: 16),
                TextField(
                  decoration: InputDecoration(
                    labelText: 'Commentaire (optionnel)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  onChanged: (value) => review = value,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: rating > 0 ? () {
                  provider.rateBooking(booking.id, rating, review);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Merci pour votre évaluation !')),
                  );
                } : null,
                child: Text('Envoyer'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmBooking(BuildContext context, BookingsProvider provider) async {
    final success = await provider.confirmBooking(booking.id);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Réservation confirmée !')),
      );
    }
  }

  void _rejectBooking(BuildContext context, BookingsProvider provider) async {
    final success = await provider.cancelBooking(booking.id, 'Refusé par le prestataire', 'PRESTATAIRE');
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Réservation refusée')),
      );
    }
  }

  void _startBooking(BuildContext context, BookingsProvider provider) async {
    final success = await provider.startBooking(booking.id);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Service démarré !')),
      );
    }
  }

  void _completeBooking(BuildContext context, BookingsProvider provider) async {
    final success = await provider.completeBooking(booking.id);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Service terminé !')),
      );
    }
  }

  void _showDetailsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Détails de la réservation'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailItem('Service', booking.serviceTitle),
              _buildDetailItem('Description', booking.serviceDescription),
              _buildDetailItem('Client', booking.clientName),
              _buildDetailItem('Téléphone', booking.clientPhone),
              _buildDetailItem('Prestataire', booking.prestataireName),
              _buildDetailItem('Date', DateFormat('dd/MM/yyyy').format(booking.bookingDate)),
              _buildDetailItem('Heure', booking.timeSlot),
              _buildDetailItem('Adresse', '${booking.address}, ${booking.city}'),
              _buildDetailItem('Prix', '${booking.amount.toStringAsFixed(2)} TND'),
              _buildDetailItem('Statut', booking.statusText),
              if (booking.isHourly && booking.hours != null)
                _buildDetailItem('Durée', '${booking.hours} heure${booking.hours! > 1 ? 's' : ''}'),
              if (booking.rating != null)
                _buildDetailItem('Note', '${booking.rating}/5'),
              if (booking.review != null)
                _buildDetailItem('Avis', booking.review!),
              if (booking.notes != null)
                _buildDetailItem('Notes', booking.notes!),
              if (booking.cancellationReason != null)
                _buildDetailItem('Raison annulation', booking.cancellationReason!),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          Text(value, style: TextStyle(fontSize: 14)),
          SizedBox(height: 8),
        ],
      ),
    );
  }
}