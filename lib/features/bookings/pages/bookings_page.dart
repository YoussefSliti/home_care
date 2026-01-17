import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../data/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/bookings_provider.dart';
import '../widgets/booking_card.dart';
import 'create_booking_page.dart';

class BookingsPage extends StatefulWidget {
  @override
  _BookingsPageState createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadBookings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _loadBookings() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final bookingsProvider = Provider.of<BookingsProvider>(context, listen: false);

      if (authProvider.user != null) {
        bookingsProvider.loadUserBookings(
            authProvider.user!.id,
            authProvider.user!.type == UserType.CLIENT ? 'CLIENT' : 'PRESTATAIRE'
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isClient = authProvider.user?.type == UserType.CLIENT;

    return Scaffold(
      appBar: AppBar(
        title: Text(isClient ? 'Mes Réservations' : 'Demandes de Service'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: isClient ? 'À venir' : 'En attente'),
            Tab(text: 'Historique'),
          ],
        ),
        actions: [
          if (isClient)
            IconButton(
              icon: Icon(Icons.add),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => CreateBookingPage()),
                );
              },
            ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          BookingsTab(isUpcoming: true, isClient: isClient),
          BookingsTab(isUpcoming: false, isClient: isClient),
        ],
      ),
    );
  }
}

class BookingsTab extends StatelessWidget {
  final bool isUpcoming;
  final bool isClient;

  const BookingsTab({
    Key? key,
    required this.isUpcoming,
    required this.isClient,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final bookingsProvider = Provider.of<BookingsProvider>(context);

    if (bookingsProvider.isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement des réservations...'),
          ],
        ),
      );
    }

    if (bookingsProvider.error.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
            SizedBox(height: 16),
            Text(
              bookingsProvider.error,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.red),
            ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                if (authProvider.user != null) {
                  bookingsProvider.loadUserBookings(
                      authProvider.user!.id,
                      isClient ? 'CLIENT' : 'PRESTATAIRE'
                  );
                }
              },
              child: Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    final bookings = isUpcoming
        ? bookingsProvider.upcomingBookings
        : bookingsProvider.pastBookings;

    // Protection supplémentaire contre les null
    if (bookings.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isUpcoming ? Icons.calendar_today : Icons.history,
              size: 80,
              color: Colors.grey[300],
            ),
            SizedBox(height: 16),
            Text(
              isUpcoming
                  ? isClient
                  ? 'Aucune réservation à venir'
                  : 'Aucune demande en attente'
                  : 'Aucun historique',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            SizedBox(height: 8),
            Text(
              isUpcoming
                  ? isClient
                  ? 'Vos prochaines réservations apparaîtront ici'
                  : 'Les nouvelles demandes apparaîtront ici'
                  : 'Vos réservations passées apparaîtront ici',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        if (authProvider.user != null) {
          await bookingsProvider.loadUserBookings(
              authProvider.user!.id,
              isClient ? 'CLIENT' : 'PRESTATAIRE'
          );
        }
      },
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: bookings.length,
        itemBuilder: (context, index) {
          // Protection contre les index invalides
          if (index >= bookings.length) {
            return SizedBox.shrink();
          }
          
          final booking = bookings[index];
          // Protection contre les bookings null
          if (booking == null) {
            return SizedBox.shrink();
          }
          
          return BookingCard(
            booking: booking,
            isClient: isClient,
          );
        },
      ),
    );
  }
}