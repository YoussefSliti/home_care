// core/services/supabase_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  // Récupérer tous les prestataires vérifiés
  Future<List<Map<String, dynamic>>> getPrestataires() async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('user_type', 'PRESTATAIRE')
          //.eq('is_verified', true)
          .order('rating', ascending: false);

      if (response.isEmpty) {
        print('Aucun prestataire trouvé dans la table profiles');
        return [];
      }

      print('${response.length} prestataires chargés depuis Supabase');
      return response;
    } catch (e) {
      print('Erreur Supabase getPrestataires: $e');
      throw Exception('Erreur Supabase: $e');
    }
  }

  // Mettre à jour la localisation d'un utilisateur
  static Future<void> updateUserLocation(String userId, double latitude, double longitude) async {
    try {
      await Supabase.instance.client
          .from('profiles')
          .update({
        'latitude': latitude,
        'longitude': longitude,
        'updated_at': DateTime.now().toIso8601String(),
      })
          .eq('id', userId);

      print('Localisation mise à jour pour l\'utilisateur $userId');
    } catch (e) {
      print('Erreur mise à jour localisation: $e');
      throw Exception('Erreur mise à jour localisation: $e');
    }
  }

  // Récupérer les prestataires par catégorie
  Future<List<Map<String, dynamic>>> getPrestatairesByCategory(String category) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('user_type', 'PRESTATAIRE')
          .eq('is_verified', true)
          .contains('service_categories', [category])
          .order('rating', ascending: false);

      return response;
    } catch (e) {
      print('Erreur Supabase getPrestatairesByCategory: $e');
      throw Exception('Erreur Supabase: $e');
    }
  }

  // Rechercher des prestataires
  Future<List<Map<String, dynamic>>> searchPrestataires(String query) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('user_type', 'PRESTATAIRE')
          .eq('is_verified', true)
          .or('full_name.ilike.%$query%,description.ilike.%$query%')
          .order('rating', ascending: false);

      return response;
    } catch (e) {
      print('Erreur Supabase searchPrestataires: $e');
      throw Exception('Erreur Supabase: $e');
    }
  }
}