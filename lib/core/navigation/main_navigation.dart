import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../data/models/user_model.dart';
import '../../features/profile/pages/profile_page.dart';
import '../../features/home/pages/home_page.dart';
import '../../features/bookings/pages/bookings_page.dart';
import '../../features/bookings/providers/bookings_provider.dart';
import '../../features/search/pages/advanced_search_page.dart';
import '../../features/dashboard/pages/prestataire_dashboard_page.dart';
import '../../features/dashboard/pages/services_management_page.dart';
import '../../features/dashboard/pages/earnings_page.dart';
import '../../features/dashboard/providers/dashboard_provider.dart';
import '../../features/messaging/pages/conversations_list_page.dart';
import '../../features/messaging/providers/messaging_provider.dart';

// Pages pour client
class SearchPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AdvancedSearchPage();
  }
}

class ChatListPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MessagingProvider(),
      child: ConversationsListPage(),
    );
  }
}

// Pages pour prestataire - maintenant importées depuis les fichiers créés

class MainNavigation extends StatefulWidget {
  @override
  _MainNavigationState createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final userType = Provider.of<AuthProvider>(context).user?.type ?? UserType.CLIENT;

    return Scaffold(
      body: _getCurrentScreen(userType),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.white,
          selectedItemColor: Color(0xFF0066CC),
          unselectedItemColor: Color(0xFF718096),
          selectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          unselectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
          type: BottomNavigationBarType.fixed,
          items: userType == UserType.CLIENT
              ? _clientBottomNavItems()
              : _prestataireBottomNavItems(),
        ),
      ),
    );
  }

  List<BottomNavigationBarItem> _clientBottomNavItems() {
    return [
      BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home),
        label: 'Accueil',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.search_outlined),
        activeIcon: Icon(Icons.search),
        label: 'Recherche',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.bookmark_border),
        activeIcon: Icon(Icons.bookmark),
        label: 'Réservations',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.chat_bubble_outline),
        activeIcon: Icon(Icons.chat),
        label: 'Messages',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.person_outline),
        activeIcon: Icon(Icons.person),
        label: 'Profil',
      ),
    ];
  }

  List<BottomNavigationBarItem> _prestataireBottomNavItems() {
    return [
      BottomNavigationBarItem(
        icon: Icon(Icons.dashboard_outlined),
        activeIcon: Icon(Icons.dashboard),
        label: 'Dashboard',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.request_page_outlined),
        activeIcon: Icon(Icons.request_page),
        label: 'Demandes',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.work_outlined),
        activeIcon: Icon(Icons.work),
        label: 'Services',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.chat_bubble_outline),
        activeIcon: Icon(Icons.chat),
        label: 'Messages',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.person_outline),
        activeIcon: Icon(Icons.person),
        label: 'Profil',
      ),
    ];
  }

  Widget _getCurrentScreen(UserType userType) {
    if (userType == UserType.CLIENT) {
      switch (_currentIndex) {
        case 0: return HomePage();
        case 1: return SearchPage();
        case 2: return ChangeNotifierProvider(
          create: (context) => BookingsProvider(),
          child: BookingsPage(),
        );
        case 3: return ChatListPage();
        case 4: return ProfilePage();
        default: return HomePage();
      }
    } else {
      switch (_currentIndex) {
        case 0: return ChangeNotifierProvider(
          create: (context) => DashboardProvider(),
          child: ChangeNotifierProvider(
            create: (context) => BookingsProvider(),
            child: PrestataireDashboardPage(),
          ),
        );
        case 1: return ChangeNotifierProvider(
          create: (context) => BookingsProvider(),
          child: BookingsPage(),
        );
        case 2: return ServicesManagementPage();
        case 3: return ChatListPage();
        case 4: return ProfilePage();
        default: return ChangeNotifierProvider(
          create: (context) => DashboardProvider(),
          child: ChangeNotifierProvider(
            create: (context) => BookingsProvider(),
            child: PrestataireDashboardPage(),
          ),
        );
      }
    }
  }
}