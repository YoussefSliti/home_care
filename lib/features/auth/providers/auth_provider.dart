// features/auth/providers/auth_provider.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../data/models/user_model.dart';

class AuthProvider with ChangeNotifier {
  UserModel? _user;
  bool _isLoading = false;
  final SupabaseClient _client = Supabase.instance.client;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;

  // Vérifier la session au démarrage
  Future<void> checkAuth() async {
    try {
      _isLoading = true;
      notifyListeners();

      final session = _client.auth.currentSession;
      if (session != null) {
        await _loadUserProfile(session.user.id);
      }
    } catch (e) {
      print('❌ Erreur vérification auth: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Charger le profil utilisateur
  Future<void> _loadUserProfile(String userId) async {
    try {
      final response = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();

      if (response == null) {
        await _createUserProfile(userId);
        return;
      }

      final data = response as Map<String, dynamic>;
      _user = UserModel.fromJson(data);

      print('✅ Profil chargé: ${_user?.email}');
    } catch (e) {
      print('❌ Erreur chargement profil: $e');
      rethrow;
    }
  }

  // Créer le profil utilisateur
  Future<void> _createUserProfile(String userId) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return;

      final profileData = {
        'id': userId,
        'email': user.email,
        'full_name': user.userMetadata?['full_name'] ?? user.email?.split('@')[0] ?? 'Utilisateur',
        'phone': user.userMetadata?['phone'] ?? '',
        'user_type': user.userMetadata?['user_type'] ?? 'CLIENT',
      };

      await _client.from('profiles').insert(profileData);

      await _loadUserProfile(userId);
      print('✅ Profil créé avec succès');
    } catch (e) {
      print('❌ Erreur création profil: $e');
      rethrow;
    }
  }

  // Connexion email
  Future<void> signIn(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = response.user;
      if (user == null) throw Exception('Utilisateur non trouvé');

      await _loadUserProfile(user.id);
      print('✅ Connexion réussie');
    } catch (e) {
      print('❌ Erreur connexion: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Inscription
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required UserType userType,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final response = await _client.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {
          'full_name': fullName,
          'phone': phone,
          'user_type': userType == UserType.CLIENT ? 'CLIENT' : 'PRESTATAIRE',
        },
      );

      final user = response.user;
      if (user == null) throw Exception('Erreur lors de la création du compte');

      await Future.delayed(Duration(seconds: 2));
      await _loadUserProfile(user.id);

      print('✅ Inscription réussie');
    } catch (e) {
      print('❌ Erreur inscription: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signInWithGitHub() async {
    try {
      await _client.auth.signInWithOAuth(
        OAuthProvider.github,
        redirectTo: 'homecare://auth-callback',
      );
    } catch (e) {
      print('❌ Erreur GitHub: $e');
      rethrow;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim().toLowerCase(),
        redirectTo: 'homecare://reset-password',
      );
    } catch (e) {
      print('❌ Erreur reset password: $e');
      rethrow;
    }
  }

  // Mettre à jour le profil - VERSION CORRIGÉE AVEC LATITUDE ET LONGITUDE
  Future<void> updateProfile({
    String? fullName,
    String? phone,
    String? description,
    double? hourlyRate,
    double? fixedRate,
    List<String>? serviceCategories,
    String? avatarUrl,
    String? address,
    String? city,
    double? latitude, // AJOUTÉ
    double? longitude, // AJOUTÉ
  }) async {
    try {
      if (_user == null) return;

      final updateData = <String, dynamic>{};
      if (fullName != null) updateData['full_name'] = fullName;
      if (phone != null) updateData['phone'] = phone;
      if (description != null) updateData['description'] = description;
      if (hourlyRate != null) updateData['hourly_rate'] = hourlyRate;
      if (fixedRate != null) updateData['fixed_rate'] = fixedRate;
      if (serviceCategories != null) updateData['service_categories'] = serviceCategories;
      if (avatarUrl != null) updateData['avatar_url'] = avatarUrl;
      if (address != null) updateData['address'] = address;
      if (city != null) updateData['city'] = city;
      if (latitude != null) updateData['latitude'] = latitude; // AJOUTÉ
      if (longitude != null) updateData['longitude'] = longitude; // AJOUTÉ

      await _client.from('profiles').update(updateData).eq('id', _user!.id);

      await _loadUserProfile(_user!.id);
      print('✅ Profil mis à jour');
    } catch (e) {
      print('❌ Erreur mise à jour profil: $e');
      rethrow;
    }
  }

  // Méthode pour mettre à jour uniquement la localisation (optionnel)
  Future<void> updateLocation(double latitude, double longitude) async {
    try {
      if (_user == null) return;

      await _client.from('profiles').update({
        'latitude': latitude,
        'longitude': longitude,
      }).eq('id', _user!.id);

      // Mettre à jour l'utilisateur local
      _user = _user!.copyWith(
        latitude: latitude,
        longitude: longitude,
      );

      notifyListeners();
      print('✅ Localisation mise à jour: $latitude, $longitude');
    } catch (e) {
      print('❌ Erreur mise à jour localisation: $e');
      rethrow;
    }
  }

  // Méthode pour forcer le rechargement du profil
  Future<void> reloadUser() async {
    try {
      if (_user != null) {
        await _loadUserProfile(_user!.id);
      }
    } catch (e) {
      print('❌ Erreur rechargement utilisateur: $e');
    }
  }

  // Méthode pour définir l'utilisateur manuellement (utile pour les tests)
  void setUser(UserModel user) {
    _user = user;
    notifyListeners();
  }

  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      _user = null;
      notifyListeners();
      print('✅ Déconnexion réussie');
    } catch (e) {
      print('❌ Erreur déconnexion: $e');
      rethrow;
    }
  }
}