import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/booking_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../bookings/providers/bookings_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/revenue_chart.dart';
import '../widgets/stat_card.dart';
import 'earnings_page.dart';
import 'services_management_page.dart';

class PrestataireDashboardPage extends StatefulWidget {
  @override
  _PrestataireDashboardPageState createState() => _PrestataireDashboardPageState();
}

class _PrestataireDashboardPageState extends State<PrestataireDashboardPage> {
  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  void _loadDashboardData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final bookingsProvider = Provider.of<BookingsProvider>(context, listen: false);
      final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);
      
      if (authProvider.user != null) {
        bookingsProvider.loadUserBookings(
          authProvider.user!.id,
          'PRESTATAIRE',
        );
        dashboardProvider.loadDashboardData(authProvider.user!.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final bookingsProvider = Provider.of<BookingsProvider>(context);
    final dashboardProvider = Provider.of<DashboardProvider>(context);

    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text('Tableau de Bord'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              if (authProvider.user != null) {
                bookingsProvider.loadUserBookings(
                  authProvider.user!.id,
                  'PRESTATAIRE',
                );
                dashboardProvider.loadDashboardData(authProvider.user!.id);
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (authProvider.user != null) {
            await bookingsProvider.loadUserBookings(
              authProvider.user!.id,
              'PRESTATAIRE',
            );
            await dashboardProvider.loadDashboardData(authProvider.user!.id);
          }
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeSection(authProvider.user),
              SizedBox(height: 24),
              _buildStatsGrid(dashboardProvider, bookingsProvider),
              SizedBox(height: 24),
              _buildRevenueSection(dashboardProvider),
              SizedBox(height: 24),
              _buildRecentBookings(bookingsProvider),
              SizedBox(height: 24),
              _buildQuickActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeSection(UserModel? user) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0066CC), Color(0xFF00C897)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bonjour, ${user?.fullName ?? 'Prestataire'} !',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Voici un aperçu de votre activité',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.2),
            ),
            child: Icon(
              Icons.dashboard,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(DashboardProvider dashboardProvider, BookingsProvider bookingsProvider) {
    final upcomingBookings = bookingsProvider.upcomingBookings;
    final completedBookings = bookingsProvider.pastBookings.where((b) => b.status == BookingStatus.COMPLETED).toList();
    
    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        StatCard(
          title: 'Demandes en attente',
          value: upcomingBookings.where((b) => b.status == BookingStatus.PENDING).length.toString(),
          icon: Icons.pending_actions,
          color: Color(0xFF0066CC),
          onTap: () {
            // Navigate to bookings page
          },
        ),
        StatCard(
          title: 'Services actifs',
          value: upcomingBookings.where((b) => 
            b.status == BookingStatus.CONFIRMED || b.status == BookingStatus.IN_PROGRESS
          ).length.toString(),
          icon: Icons.work,
          color: Color(0xFF00C897),
          onTap: () {
            // Navigate to bookings page
          },
        ),
        StatCard(
          title: 'Revenus du mois',
          value: '${dashboardProvider.monthlyRevenue.toStringAsFixed(0)} TND',
          icon: Icons.attach_money,
          color: Color(0xFFED8936),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => EarningsPage()),
            );
          },
        ),
        StatCard(
          title: 'Note moyenne',
          value: dashboardProvider.averageRating > 0
              ? '${dashboardProvider.averageRating.toStringAsFixed(1)}/5'
              : 'N/A',
          icon: Icons.star,
          color: Color(0xFF9F7AEA),
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildRevenueSection(DashboardProvider dashboardProvider) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Revenus (7 derniers jours)',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => EarningsPage()),
                    );
                  },
                  child: Text('Voir tout'),
                ),
              ],
            ),
            SizedBox(height: 16),
            Container(
              height: 200,
              child: RevenueChart(
                dailyRevenue: dashboardProvider.last7DaysRevenue,
              ),
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildRevenueSummary(
                  'Aujourd\'hui',
                  dashboardProvider.todayRevenue,
                  Color(0xFF00C897),
                ),
                _buildRevenueSummary(
                  'Cette semaine',
                  dashboardProvider.weeklyRevenue,
                  Color(0xFF0066CC),
                ),
                _buildRevenueSummary(
                  'Ce mois',
                  dashboardProvider.monthlyRevenue,
                  Color(0xFFED8936),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueSummary(String label, double value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 4),
        Text(
          '${value.toStringAsFixed(0)} TND',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildRecentBookings(BookingsProvider bookingsProvider) {
    final recentBookings = bookingsProvider.upcomingBookings.take(5).toList();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Demandes récentes',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Navigate to bookings page
                  },
                  child: Text('Voir tout'),
                ),
              ],
            ),
            SizedBox(height: 16),
            if (recentBookings.isEmpty)
              Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.inbox, size: 48, color: Colors.grey[300]),
                      SizedBox(height: 8),
                      Text(
                        'Aucune demande récente',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...recentBookings.map((booking) => _buildBookingItem(booking)),
          ],
        ),
      ),
    );
  }

  Widget _buildBookingItem(BookingModel booking) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: booking.statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              booking.statusIcon,
              color: booking.statusColor,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.serviceTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '${DateFormat('dd/MM/yyyy').format(booking.bookingDate)} • ${booking.timeSlot}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: booking.statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              booking.statusText,
              style: TextStyle(
                fontSize: 10,
                color: booking.statusColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Actions rapides',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.5,
          children: [
            _buildActionCard(
              'Gérer mes services',
              Icons.build,
              Color(0xFF0066CC),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ServicesManagementPage()),
                );
              },
            ),
            _buildActionCard(
              'Voir mes revenus',
              Icons.attach_money,
              Color(0xFF00C897),
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => EarningsPage()),
                );
              },
            ),
            _buildActionCard(
              'Mes demandes',
              Icons.request_page,
              Color(0xFFED8936),
              () {
                // Navigate to bookings
              },
            ),
            _buildActionCard(
              'Mon profil',
              Icons.person,
              Color(0xFF9F7AEA),
              () {
                // Navigate to profile
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

