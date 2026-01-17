import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/booking_model.dart';

class DashboardProvider with ChangeNotifier {
  double _monthlyRevenue = 0.0;
  double _weeklyRevenue = 0.0;
  double _todayRevenue = 0.0;
  double _averageRating = 0.0;
  List<double> _last7DaysRevenue = [0, 0, 0, 0, 0, 0, 0];
  bool _isLoading = false;

  double get monthlyRevenue => _monthlyRevenue;
  double get weeklyRevenue => _weeklyRevenue;
  double get todayRevenue => _todayRevenue;
  double get averageRating => _averageRating;
  List<double> get last7DaysRevenue => _last7DaysRevenue;
  bool get isLoading => _isLoading;

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> loadDashboardData(String prestataireId) async {
    _isLoading = true;
    notifyListeners();

    try {
      // Charger les bookings complétés
      final response = await _supabase
          .from('bookings')
          .select()
          .eq('prestataire_id', prestataireId)
          .eq('status', 'COMPLETED')
          .order('created_at', ascending: false);

      final completedBookings = <BookingModel>[];
      for (var json in response) {
        try {
          final booking = BookingModel.fromJson(json);
          completedBookings.add(booking);
        } catch (e) {
          print('Erreur parsing booking: $e');
          // Continuer avec les autres bookings
        }
      }

      // Calculer les revenus
      _calculateRevenues(completedBookings);
      
      // Calculer la note moyenne
      _calculateAverageRating(completedBookings);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      print('Erreur loadDashboardData: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  void _calculateRevenues(List<BookingModel> bookings) {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfToday = DateTime(now.year, now.month, now.day);

    _monthlyRevenue = 0.0;
    _weeklyRevenue = 0.0;
    _todayRevenue = 0.0;
    _last7DaysRevenue = [0, 0, 0, 0, 0, 0, 0];

    for (var booking in bookings) {
      final bookingDate = booking.createdAt;
      final amount = booking.amount;

      // Revenus du mois
      if (bookingDate.isAfter(startOfMonth)) {
        _monthlyRevenue += amount;
      }

      // Revenus de la semaine
      if (bookingDate.isAfter(startOfWeek)) {
        _weeklyRevenue += amount;
      }

      // Revenus d'aujourd'hui
      if (bookingDate.isAfter(startOfToday)) {
        _todayRevenue += amount;
      }

      // Revenus des 7 derniers jours
      final daysAgo = now.difference(bookingDate).inDays;
      if (daysAgo >= 0 && daysAgo < 7) {
        _last7DaysRevenue[6 - daysAgo] += amount;
      }
    }
  }

  void _calculateAverageRating(List<BookingModel> bookings) {
    final ratedBookings = bookings.where((b) => b.rating != null).toList();
    if (ratedBookings.isEmpty) {
      _averageRating = 0.0;
      return;
    }

    final totalRating = ratedBookings.fold<double>(
      0.0,
      (sum, booking) => sum + (booking.rating ?? 0),
    );
    _averageRating = totalRating / ratedBookings.length;
  }
}

