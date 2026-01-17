import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/booking_model.dart';
import '../../../core/services/supabase_service.dart';

class BookingsProvider with ChangeNotifier {
  List<BookingModel> _bookings = [];
  bool _isLoading = false;
  String _error = '';

  List<BookingModel> get bookings => _bookings;
  bool get isLoading => _isLoading;
  String get error => _error;

  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> loadUserBookings(String userId, String userType) async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      final String column = userType == 'CLIENT' ? 'client_id' : 'prestataire_id';

      final response = await _supabase
          .from('bookings')
          .select()
          .eq(column, userId)
          .order('created_at', ascending: false);

      if (response.isEmpty) {
        _bookings = [];
      } else {
        _bookings = [];
        for (var json in response) {
          try {
            final booking = BookingModel.fromJson(json);
            _bookings.add(booking);
          } catch (e) {
            print('⚠️ Erreur parsing booking: $e');
            print('JSON: $json');
            // Continuer avec les autres bookings au lieu de tout arrêter
          }
        }
      }

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Erreur lors du chargement des réservations';
      _isLoading = false;
      notifyListeners();
      print('Erreur loadUserBookings: $e');
    }
  }

  Future<bool> createBooking(BookingModel booking) async {
    try {
      final response = await _supabase
          .from('bookings')
          .insert(booking.toJson())
          .select();

      if (response.isNotEmpty) {
        _bookings.insert(0, BookingModel.fromJson(response.first));
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _error = 'Erreur lors de la création de la réservation';
      notifyListeners();
      print('Erreur createBooking: $e');
      return false;
    }
  }

  Future<bool> cancelBooking(String bookingId, String reason, String userType) async {
    try {
      final response = await _supabase
          .from('bookings')
          .update({
        'status': 'CANCELLED',
        'cancellation_reason': reason,
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', bookingId)
          .select();

      if (response.isNotEmpty) {
        final index = _bookings.indexWhere((b) => b.id == bookingId);
        if (index != -1) {
          _bookings[index] = BookingModel.fromJson(response.first);
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      _error = 'Erreur lors de l\'annulation';
      notifyListeners();
      print('Erreur cancelBooking: $e');
      return false;
    }
  }

  Future<bool> confirmBooking(String bookingId) async {
    try {
      final response = await _supabase
          .from('bookings')
          .update({
        'status': 'CONFIRMED',
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', bookingId)
          .select();

      if (response.isNotEmpty) {
        final index = _bookings.indexWhere((b) => b.id == bookingId);
        if (index != -1) {
          _bookings[index] = BookingModel.fromJson(response.first);
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      _error = 'Erreur lors de la confirmation';
      notifyListeners();
      print('Erreur confirmBooking: $e');
      return false;
    }
  }

  Future<bool> startBooking(String bookingId) async {
    try {
      final response = await _supabase
          .from('bookings')
          .update({
        'status': 'IN_PROGRESS',
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', bookingId)
          .select();

      if (response.isNotEmpty) {
        final index = _bookings.indexWhere((b) => b.id == bookingId);
        if (index != -1) {
          _bookings[index] = BookingModel.fromJson(response.first);
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      _error = 'Erreur lors du démarrage';
      notifyListeners();
      print('Erreur startBooking: $e');
      return false;
    }
  }

  Future<bool> completeBooking(String bookingId) async {
    try {
      final response = await _supabase
          .from('bookings')
          .update({
        'status': 'COMPLETED',
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', bookingId)
          .select();

      if (response.isNotEmpty) {
        final index = _bookings.indexWhere((b) => b.id == bookingId);
        if (index != -1) {
          _bookings[index] = BookingModel.fromJson(response.first);
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      _error = 'Erreur lors de la complétion';
      notifyListeners();
      print('Erreur completeBooking: $e');
      return false;
    }
  }

  Future<bool> rateBooking(String bookingId, double rating, String review) async {
    try {
      final response = await _supabase
          .from('bookings')
          .update({
        'rating': rating,
        'review': review,
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', bookingId)
          .select();

      if (response.isNotEmpty) {
        final index = _bookings.indexWhere((b) => b.id == bookingId);
        if (index != -1) {
          _bookings[index] = BookingModel.fromJson(response.first);
          notifyListeners();
        }
        return true;
      }
      return false;
    } catch (e) {
      _error = 'Erreur lors de l\'évaluation';
      notifyListeners();
      print('Erreur rateBooking: $e');
      return false;
    }
  }

  List<BookingModel> get upcomingBookings {
    return _bookings.where((booking) {
      return booking.status == BookingStatus.PENDING ||
          booking.status == BookingStatus.CONFIRMED ||
          booking.status == BookingStatus.IN_PROGRESS;
    }).toList();
  }

  List<BookingModel> get pastBookings {
    return _bookings.where((booking) {
      return booking.status == BookingStatus.COMPLETED ||
          booking.status == BookingStatus.CANCELLED ||
          booking.status == BookingStatus.REJECTED;
    }).toList();
  }

  void clearError() {
    _error = '';
    notifyListeners();
  }
}