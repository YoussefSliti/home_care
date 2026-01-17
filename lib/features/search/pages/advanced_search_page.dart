import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/location_service.dart';
import '../../../data/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/prestataires_provider.dart';
import '../../home/widgets/prestataire_card.dart';
import '../../bookings/pages/create_booking_page.dart';

class AdvancedSearchPage extends StatefulWidget {
  @override
  _AdvancedSearchPageState createState() => _AdvancedSearchPageState();
}

class _AdvancedSearchPageState extends State<AdvancedSearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Tous';
  String _sortOption = 'pertinence';
  double? _maxPrice;
  double? _minRating;
  double? _maxDistance;
  bool _showVerifiedOnly = false;
  double? _userLatitude;
  double? _userLongitude;

  @override
  void initState() {
    super.initState();
    _loadUserLocation();
  }

  void _loadUserLocation() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = Provider.of<AuthProvider>(context, listen: false).user;
      if (user?.latitude != null && user?.longitude != null) {
        setState(() {
          _userLatitude = user!.latitude;
          _userLongitude = user.longitude;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Recherche Avancée'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: Column(
        children: [
          _buildSearchHeader(),
          Expanded(
            child: Consumer<PrestatairesProvider>(
              builder: (context, provider, child) {
                final filteredPrestataires = _filterPrestataires(provider.prestataires);
                return _buildResults(filteredPrestataires);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSearchBar(),
          SizedBox(height: 16),
          _buildQuickFilters(),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => _showAdvancedFilters(),
                  icon: Icon(Icons.tune, size: 18),
                  label: Text('Filtres avancés'),
                  style: TextButton.styleFrom(
                    foregroundColor: Color(0xFF0066CC),
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: PopupMenuButton<String>(
                  onSelected: (value) {
                    setState(() {
                      _sortOption = value;
                    });
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'pertinence', child: Text('Pertinence')),
                    PopupMenuItem(value: 'rating', child: Text('Meilleures notes')),
                    PopupMenuItem(value: 'experience', child: Text('Plus d\'expérience')),
                    PopupMenuItem(value: 'prix-croissant', child: Text('Prix croissant')),
                    PopupMenuItem(value: 'prix-decroissant', child: Text('Prix décroissant')),
                    PopupMenuItem(value: 'distance', child: Text('Plus proche')),
                  ],
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.sort, size: 16, color: Colors.grey[600]),
                      SizedBox(width: 4),
                      Text('Trier'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Rechercher un prestataire, un service...',
          prefixIcon: Icon(Icons.search, color: Color(0xFF0066CC)),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildQuickFilters() {
    final categories = ['Tous', 'Ménage', 'Plomberie', 'Électricité', 'Jardinage', 'Déménagement', 'Cours'];
    
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          return Padding(
            padding: EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(category),
              selected: _selectedCategory == category,
              onSelected: (selected) {
                setState(() {
                  _selectedCategory = selected ? category : 'Tous';
                });
              },
              selectedColor: Color(0xFF0066CC),
              labelStyle: TextStyle(
                color: _selectedCategory == category ? Colors.white : Colors.black,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showAdvancedFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _buildAdvancedFiltersSheet(),
    );
  }

  Widget _buildAdvancedFiltersSheet() {
    return Container(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Filtres Avancés',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          SizedBox(height: 24),
          _buildPriceFilter(),
          SizedBox(height: 20),
          _buildRatingFilter(),
          SizedBox(height: 20),
          _buildDistanceFilter(),
          SizedBox(height: 20),
          SwitchListTile(
            title: Text('Prestataires vérifiés uniquement'),
            value: _showVerifiedOnly,
            onChanged: (value) {
              setState(() {
                _showVerifiedOnly = value;
              });
            },
            activeColor: Color(0xFF0066CC),
          ),
          SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _maxPrice = null;
                      _minRating = null;
                      _maxDistance = null;
                      _showVerifiedOnly = false;
                    });
                    Navigator.pop(context);
                  },
                  child: Text('Réinitialiser'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF0066CC),
                  ),
                  child: Text('Appliquer'),
                ),
              ),
            ],
          ),
          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    );
  }

  Widget _buildPriceFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Prix maximum (TND/h)', style: TextStyle(fontWeight: FontWeight.w600)),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _maxPrice ?? 100,
                min: 10,
                max: 200,
                divisions: 19,
                label: '${(_maxPrice ?? 100).toStringAsFixed(0)} TND/h',
                onChanged: (value) {
                  setState(() {
                    _maxPrice = value;
                  });
                },
                activeColor: Color(0xFF0066CC),
              ),
            ),
            Container(
              width: 60,
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${(_maxPrice ?? 100).toStringAsFixed(0)}',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRatingFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Note minimum', style: TextStyle(fontWeight: FontWeight.w600)),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _minRating ?? 0,
                min: 0,
                max: 5,
                divisions: 10,
                label: '${(_minRating ?? 0).toStringAsFixed(1)} ⭐',
                onChanged: (value) {
                  setState(() {
                    _minRating = value;
                  });
                },
                activeColor: Color(0xFF0066CC),
              ),
            ),
            Container(
              width: 60,
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${(_minRating ?? 0).toStringAsFixed(1)}',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDistanceFilter() {
    if (_userLatitude == null || _userLongitude == null) {
      return SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Distance maximum (km)', style: TextStyle(fontWeight: FontWeight.w600)),
        SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _maxDistance ?? 50,
                min: 1,
                max: 50,
                divisions: 49,
                label: '${(_maxDistance ?? 50).toStringAsFixed(0)} km',
                onChanged: (value) {
                  setState(() {
                    _maxDistance = value;
                  });
                },
                activeColor: Color(0xFF0066CC),
              ),
            ),
            Container(
              width: 60,
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${(_maxDistance ?? 50).toStringAsFixed(0)}',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<UserModel> _filterPrestataires(List<UserModel> prestataires) {
    List<UserModel> filtered = List.from(prestataires);

    // Filtre par catégorie
    if (_selectedCategory != 'Tous') {
      filtered = filtered.where((p) {
        return p.serviceCategories?.any((service) =>
            service.toLowerCase().contains(_selectedCategory.toLowerCase())) ?? false;
      }).toList();
    }

    // Filtre par recherche textuelle
    if (_searchController.text.isNotEmpty) {
      filtered = filtered.where((p) {
        return p.fullName.toLowerCase().contains(_searchController.text.toLowerCase()) ||
            (p.description?.toLowerCase().contains(_searchController.text.toLowerCase()) ?? false) ||
            (p.serviceCategories?.any((service) =>
                service.toLowerCase().contains(_searchController.text.toLowerCase())) ?? false);
      }).toList();
    }

    // Filtre par prix
    if (_maxPrice != null) {
      filtered = filtered.where((p) {
        final rate = p.hourlyRate ?? p.fixedRate ?? 0;
        return rate <= _maxPrice!;
      }).toList();
    }

    // Filtre par note
    if (_minRating != null && _minRating! > 0) {
      filtered = filtered.where((p) {
        return (p.rating ?? 0) >= _minRating!;
      }).toList();
    }

    // Filtre par distance
    if (_maxDistance != null && _userLatitude != null && _userLongitude != null) {
      filtered = filtered.where((p) {
        if (p.latitude == null || p.longitude == null) return false;
        final distance = LocationService.calculateDistance(
          _userLatitude!, _userLongitude!,
          p.latitude!, p.longitude!,
        );
        return distance <= _maxDistance!;
      }).toList();
    }

    // Filtre par vérification
    if (_showVerifiedOnly) {
      filtered = filtered.where((p) => p.isVerified == true).toList();
    }

    // Tri
    switch (_sortOption) {
      case 'rating':
        filtered.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
        break;
      case 'experience':
        filtered.sort((a, b) => (b.completedJobs ?? 0).compareTo(a.completedJobs ?? 0));
        break;
      case 'prix-croissant':
        filtered.sort((a, b) {
          final rateA = a.hourlyRate ?? a.fixedRate ?? 0;
          final rateB = b.hourlyRate ?? b.fixedRate ?? 0;
          return rateA.compareTo(rateB);
        });
        break;
      case 'prix-decroissant':
        filtered.sort((a, b) {
          final rateA = a.hourlyRate ?? a.fixedRate ?? 0;
          final rateB = b.hourlyRate ?? b.fixedRate ?? 0;
          return rateB.compareTo(rateA);
        });
        break;
      case 'distance':
        if (_userLatitude != null && _userLongitude != null) {
          filtered.sort((a, b) {
            if (a.latitude == null || a.longitude == null) return 1;
            if (b.latitude == null || b.longitude == null) return -1;
            final distanceA = LocationService.calculateDistance(
              _userLatitude!, _userLongitude!,
              a.latitude!, a.longitude!,
            );
            final distanceB = LocationService.calculateDistance(
              _userLatitude!, _userLongitude!,
              b.latitude!, b.longitude!,
            );
            return distanceA.compareTo(distanceB);
          });
        }
        break;
    }

    return filtered;
  }

  Widget _buildResults(List<UserModel> prestataires) {
    if (prestataires.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
            SizedBox(height: 16),
            Text(
              'Aucun résultat trouvé',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            SizedBox(height: 8),
            Text(
              'Essayez de modifier vos critères de recherche',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.grey[50],
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
              SizedBox(width: 8),
              Text(
                '${prestataires.length} prestataire${prestataires.length > 1 ? 's' : ''} trouvé${prestataires.length > 1 ? 's' : ''}',
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(16),
            itemCount: prestataires.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: PrestataireCard(
                  prestataire: prestataires[index],
                  userLatitude: _userLatitude,
                  userLongitude: _userLongitude,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CreateBookingPage(prestataire: prestataires[index]),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

