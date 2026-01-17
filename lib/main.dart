import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/app_constants.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/pages/auth_wrapper.dart';
import 'core/themes/app_theme.dart';
import 'features/bookings/providers/bookings_provider.dart';
import 'features/home/providers/prestataires_provider.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/messaging/providers/messaging_provider.dart';
import 'features/messaging/providers/call_provider.dart';
import 'features/notifications/providers/notifications_provider.dart';
import 'core/widgets/notification_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation Supabase
  await Supabase.initialize(
    url: AppConstants.supabaseUrl,
    anonKey: AppConstants.supabaseAnonKey,
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PrestatairesProvider()),
        ChangeNotifierProvider(create: (_) => BookingsProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => MessagingProvider()),
        ChangeNotifierProvider(create: (_) => CallProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
      ],
      child: NotificationHandler(
        child: MaterialApp(
          title: 'HomeCare Tunisie',
          theme: AppTheme.lightTheme,
          home: AuthWrapper(),
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
  }
}