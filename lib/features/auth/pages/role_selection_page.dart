import 'package:flutter/material.dart';
import '../../../data/models/user_model.dart';
import 'signup_page.dart';

class RoleSelectionPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Choisir un rôle'),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo et titre
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Color(0xFF0066CC).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.home_work, size: 50, color: Color(0xFF0066CC)),
            ),
            SizedBox(height: 20),
            Text(
              'Choisissez votre rôle',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Comment souhaitez-vous utiliser HomeCare ?',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF718096),
              ),
            ),
            SizedBox(height: 40),

            // Carte Client
            _buildRoleCard(
              context,
              title: 'Client',
              subtitle: 'Je cherche des services à domicile',
              icon: Icons.person,
              color: Color(0xFF0066CC),
              onTap: () => _navigateToSignUp(context, UserType.CLIENT),
            ),
            SizedBox(height: 20),

            // Carte Prestataire
            _buildRoleCard(
              context,
              title: 'Prestataire',
              subtitle: 'Je propose mes services',
              icon: Icons.business_center,
              color: Color(0xFF00C897),
              onTap: () => _navigateToSignUp(context, UserType.PRESTATAIRE),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(
      BuildContext context, {
        required String title,
        required String subtitle,
        required IconData icon,
        required Color color,
        required VoidCallback onTap,
      }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF718096),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: color),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToSignUp(BuildContext context, UserType userType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SignUpPage(userType: userType),
      ),
    );
  }
}