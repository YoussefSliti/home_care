// features/home/widgets/prestataire_card.dart
import 'package:flutter/material.dart';
import '../../../core/services/location_service.dart';
import '../../../data/models/user_model.dart';

class PrestataireCard extends StatelessWidget {
  final UserModel prestataire;
  final VoidCallback? onTap;
  final double? userLatitude;
  final double? userLongitude;

  const PrestataireCard({
    Key? key,
    required this.prestataire,
    this.onTap,
    this.userLatitude,
    this.userLongitude,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    double? distance;
    if (userLatitude != null &&
        userLongitude != null &&
        prestataire.latitude != null &&
        prestataire.longitude != null) {
      distance = LocationService.calculateDistance(
        userLatitude!, userLongitude!,
        prestataire.latitude!, prestataire.longitude!,
      );
    }

    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAvatar(),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(distance),
                    SizedBox(height: 8),
                    _buildDescription(),
                    SizedBox(height: 12),
                    _buildServices(),
                    SizedBox(height: 8),
                    _buildFooter(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return Stack(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.grey[200],
            image: prestataire.avatarUrl != null && prestataire.avatarUrl!.isNotEmpty
                ? DecorationImage(
              image: NetworkImage(prestataire.avatarUrl!),
              fit: BoxFit.cover,
            )
                : null,
          ),
          child: prestataire.avatarUrl == null || prestataire.avatarUrl!.isEmpty
              ? Icon(Icons.person, size: 40, color: Colors.grey[400])
              : null,
        ),
        if (prestataire.isVerified == true)
          Positioned(
            top: 4,
            right: 4,
            child: Container(
              padding: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.verified, size: 12, color: Colors.white),
            ),
          ),
      ],
    );
  }

  Widget _buildHeader(double? distance) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                prestataire.fullName,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: 2),
              if (prestataire.city != null)
                Row(
                  children: [
                    Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Text(
                      prestataire.city!,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    if (distance != null) ...[
                      SizedBox(width: 8),
                      Text(
                        '• ${distance.toStringAsFixed(1)} km',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF00C897),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
        _buildRating(),
      ],
    );
  }

  Widget _buildRating() {
    return Row(
      children: [
        Icon(Icons.star, color: Colors.amber, size: 16),
        SizedBox(width: 4),
        Text(
          prestataire.rating?.toStringAsFixed(1) ?? '4.5',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF2D3748),
          ),
        ),
      ],
    );
  }

  Widget _buildDescription() {
    return Text(
      prestataire.description ?? 'Prestataire de services professionnels',
      style: TextStyle(
        fontSize: 14,
        color: Colors.grey[700],
        height: 1.4,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildServices() {
    final services = prestataire.serviceCategories?.take(3).toList() ?? [];

    if (services.isEmpty) return SizedBox();

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: services.map((service) {
        return Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Color(0xFF0066CC).withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            service,
            style: TextStyle(
              color: Color(0xFF0066CC),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(Icons.work, size: 14, color: Colors.grey[600]),
            SizedBox(width: 4),
            Text(
              '${prestataire.completedJobs ?? 0} missions',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        if (prestataire.hourlyRate != null || prestataire.fixedRate != null)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Color(0xFF00C897).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _buildPriceText(),
              style: TextStyle(
                color: Color(0xFF00C897),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  String _buildPriceText() {
    if (prestataire.fixedRate != null) {
      return '${prestataire.fixedRate} TND';
    } else if (prestataire.hourlyRate != null) {
      return '${prestataire.hourlyRate} TND/h';
    }
    return 'Sur devis';
  }
}