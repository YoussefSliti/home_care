import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../data/models/booking_model.dart';
import '../providers/bookings_provider.dart';
import 'booking_actions.dart';

class BookingCard extends StatelessWidget {
  final BookingModel booking;
  final bool isClient;

  const BookingCard({
    Key? key,
    required this.booking,
    required this.isClient,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec statut
            _buildHeader(context),

            SizedBox(height: 12),

            // Informations du service
            _buildServiceInfo(),

            SizedBox(height: 12),

            // Date et heure
            _buildDateTimeInfo(),

            SizedBox(height: 12),

            // Adresse
            _buildAddressInfo(),

            SizedBox(height: 12),

            // Prix
            _buildPriceInfo(),

            SizedBox(height: 12),

            // Actions
            BookingActions(booking: booking, isClient: isClient),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                (isClient ? booking.prestataireName : booking.clientName).isNotEmpty
                    ? (isClient ? booking.prestataireName : booking.clientName)
                    : 'Nom non disponible',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 4),
              Text(
                booking.serviceTitle.isNotEmpty ? booking.serviceTitle : 'Service',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: booking.statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(booking.statusIcon, size: 16, color: booking.statusColor),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  booking.statusText,
                  style: TextStyle(
                    color: booking.statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildServiceInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Description du service',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        SizedBox(height: 4),
        Text(
          booking.serviceDescription.isNotEmpty ? booking.serviceDescription : 'Aucune description',
          style: TextStyle(fontSize: 14, color: Colors.grey[700]),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _buildDateTimeInfo() {
    return Row(
      children: [
        _buildInfoItem(Icons.calendar_today, DateFormat('dd/MM/yyyy').format(booking.bookingDate)),
        SizedBox(width: 16),
        _buildInfoItem(Icons.access_time, booking.timeSlot),
      ],
    );
  }

  Widget _buildAddressInfo() {
    final addressText = '${booking.address.isNotEmpty ? booking.address : 'Adresse non spécifiée'}, ${booking.city.isNotEmpty ? booking.city : 'Ville non spécifiée'}';
    return Row(
      children: [
        Expanded(
          child: _buildInfoItem(Icons.location_on, addressText),
        ),
      ],
    );
  }

  Widget _buildPriceInfo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Montant',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        Text(
          '${booking.amount.toStringAsFixed(2)} TND',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF00C897),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        SizedBox(width: 6),
        Flexible(
          child: Text(
            text.isNotEmpty ? text : 'Non spécifié',
            style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}