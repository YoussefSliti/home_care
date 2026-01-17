// features/home/providers/prestataires_provider.dart
import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../../data/models/user_model.dart';

class PrestatairesProvider with ChangeNotifier {
  List<UserModel> _prestataires = [];
  bool _isLoading = false;
  String _error = '';
  bool _hasData = false;

  List<UserModel> get prestataires => _prestataires;
  bool get isLoading => _isLoading;
  String get error => _error;
  bool get hasData => _hasData;

  Future<void> loadPrestataires() async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      print('Début du chargement des prestataires depuis profiles...');

      final data = await SupabaseService().getPrestataires();
      print('Données brutes reçues de Supabase: ${data.length} éléments');

      _prestataires = data.map((json) {
        try {
          return UserModel.fromJson(json);
        } catch (e) {
          print('Erreur conversion JSON pour user: $json, erreur: $e');
          return _createDefaultUser(json);
        }
      }).toList();

      _hasData = _prestataires.isNotEmpty;
      print('${_prestataires.length} prestataires convertis avec succès');

    } catch (e) {
      _error = 'Erreur lors du chargement des prestataires: $e';
      print(_error);

      if (kDebugMode) {
        print('Utilisation des données mockées pour le développement');
        _prestataires = _getMockPrestataires();
        _hasData = _prestataires.isNotEmpty;
      } else {
        _prestataires = [];
        _hasData = false;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  UserModel _createDefaultUser(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? 'unknown',
      email: json['email']?.toString() ?? 'email@inconnu.com',
      fullName: json['full_name']?.toString() ?? 'Prestataire Inconnu',
      phone: json['phone']?.toString() ?? '',
      type: UserType.PRESTATAIRE,
      createdAt: DateTime.now(),
      avatarUrl: json['avatar_url']?.toString(),
      description: json['description']?.toString() ?? 'Service professionnel',
      hourlyRate: _parseDouble(json['hourly_rate']),
      fixedRate: _parseDouble(json['fixed_rate']),
      serviceCategories: _parseServiceCategories(json['service_categories']),
      rating: _parseDouble(json['rating']) ?? 4.0,
      completedJobs: _parseInt(json['completed_jobs']) ?? 0,
      address: json['address']?.toString(),
      city: json['city']?.toString(),
      isVerified: json['is_verified'] ?? false,
      latitude: _parseDouble(json['latitude']),
      longitude: _parseDouble(json['longitude']),
    );
  }

  double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  List<String>? _parseServiceCategories(dynamic categories) {
    if (categories == null) return ['Service Général'];
    if (categories is List) {
      return categories.map((e) => e.toString()).toList();
    }
    return ['Service Général'];
  }

  Future<void> refreshPrestataires() async {
    await loadPrestataires();
  }

  List<UserModel> getPrestatairesByCategory(String category) {
    if (category == 'Tous') return _prestataires;

    return _prestataires
        .where((prestataire) =>
    prestataire.serviceCategories?.any((service) =>
        service.toLowerCase().contains(category.toLowerCase())) ?? false)
        .toList();
  }

  List<UserModel> searchPrestataires(String query) {
    if (query.isEmpty) return _prestataires;

    return _prestataires.where((prestataire) {
      return prestataire.fullName.toLowerCase().contains(query.toLowerCase()) ||
          prestataire.description!.toLowerCase().contains(query.toLowerCase()) ?? false ||
          prestataire.serviceCategories!.any((service) =>
              service.toLowerCase().contains(query.toLowerCase())) ?? false;
    }).toList();
  }

  List<UserModel> _getMockPrestataires() {
    return [
      UserModel(
        id: '1',
        email: 'plombier@example.com',
        fullName: 'Jean Dupont',
        phone: '+33123456789',
        type: UserType.PRESTATAIRE,
        createdAt: DateTime.now(),
        avatarUrl: null,
        description: 'Plombier professionnel avec 10 ans d\'expérience. Réparation, installation et dépannage urgent.',
        hourlyRate: 45.0,
        fixedRate: null,
        serviceCategories: ['Plomberie', 'Dépannage', 'Installation'],
        rating: 4.8,
        completedJobs: 127,
        address: '123 Rue de la République',
        city: 'Paris',
        isVerified: true,
        latitude: 48.8566,
        longitude: 2.3522,
      ),
      UserModel(
        id: '2',
        email: 'electricien@example.com',
        fullName: 'Marie Martin',
        phone: '+33123456790',
        type: UserType.PRESTATAIRE,
        createdAt: DateTime.now(),
        avatarUrl: null,
        description: 'Électricienne certifiée, interventions rapides 7j/7. Installation et mise aux normes.',
        hourlyRate: 50.0,
        fixedRate: null,
        serviceCategories: ['Électricité', 'Installation', 'Dépannage'],
        rating: 4.9,
        completedJobs: 89,
        address: '456 Avenue des Champs',
        city: 'Lyon',
        isVerified: true,
        latitude: 45.7640,
        longitude: 4.8357,
      ),
    ];
  }
}