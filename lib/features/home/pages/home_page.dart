// features/home/pages/home_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/services/location_service.dart';
import '../../../data/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/prestataires_provider.dart';
import '../widgets/prestataire_card.dart';
import '../../bookings/pages/create_booking_page.dart'; // IMPORT AJOUTÉ

class HomePage extends StatefulWidget {
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Tous';
  String _sortOption = 'pertinence';
  double? _userLatitude;
  double? _userLongitude;
  bool _showNearbyOnly = false;

  @override
  void initState() {
    super.initState();
    _initializeData();
    _loadUserLocation();
  }

  void _initializeData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prestatairesProvider = Provider.of<PrestatairesProvider>(context, listen: false);
      print('Initialisation du chargement des prestataires...');
      prestatairesProvider.loadPrestataires();
    });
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
    final user = Provider.of<AuthProvider>(context).user;
    final isProvider = user?.type == UserType.PRESTATAIRE;

    return Scaffold(
      appBar: AppBar(
        title: Text('HomeCare'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        actions: [
          IconButton(
            icon: Icon(Icons.notifications_outlined),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {
              final prestatairesProvider = Provider.of<PrestatairesProvider>(context, listen: false);
              prestatairesProvider.refreshPrestataires();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeSection(user),
            SizedBox(height: 24),
            if (!isProvider) _buildClientHome(),
            if (isProvider) _buildProviderHome(),
          ],
        ),
      ),
    );
  }

  Widget _buildClientHome() {
    return Consumer<PrestatairesProvider>(
      builder: (context, prestatairesProvider, child) {
        if (prestatairesProvider.error.isNotEmpty && !prestatairesProvider.hasData) {
          return _buildErrorSection(prestatairesProvider);
        }

        List<UserModel> filteredPrestataires = _filterAndSortPrestataires(
          prestatairesProvider.prestataires,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSearchBar(),
            SizedBox(height: 20),
            _buildPopularServices(),
            SizedBox(height: 24),
            _buildFilterSection(prestatairesProvider, filteredPrestataires),
            SizedBox(height: 16),
            _buildPrestatairesList(prestatairesProvider, filteredPrestataires),
          ],
        );
      },
    );
  }

  Widget _buildErrorSection(PrestatairesProvider provider) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange),
          ),
          child: Column(
            children: [
              Icon(Icons.warning, color: Colors.orange, size: 40),
              SizedBox(height: 12),
              Text(
                'Erreur de chargement',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange[800],
                ),
              ),
              SizedBox(height: 8),
              Text(
                provider.error,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.orange[700]),
              ),
              SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => provider.refreshPrestataires(),
                child: Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 20),
        _buildPopularServices(),
      ],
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
          prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
            icon: Icon(Icons.clear),
            onPressed: () {
              _searchController.clear();
              setState(() {});
            },
          )
              : null,
        ),
      ),
    );
  }

  Widget _buildPopularServices() {
    final popularServices = [
      {'emoji': '🧹', 'title': 'Ménage', 'category': 'Ménage'},
      {'emoji': '🔧', 'title': 'Plomberie', 'category': 'Plomberie'},
      {'emoji': '⚡', 'title': 'Électricité', 'category': 'Électricité'},
      {'emoji': '🌿', 'title': 'Jardinage', 'category': 'Jardinage'},
      {'emoji': '🚚', 'title': 'Déménagement', 'category': 'Déménagement'},
      {'emoji': '📚', 'title': 'Cours', 'category': 'Cours'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Services populaires',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D3748),
          ),
        ),
        SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: popularServices.map((service) {
            return _buildServiceCard(
              service['emoji']!,
              service['title']!,
              service['category']!,
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildServiceCard(String emoji, String title, String category) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedCategory = category;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: TextStyle(fontSize: 24)),
              SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterSection(PrestatairesProvider provider, List<UserModel> prestataires) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Prestataires disponibles (${prestataires.length})',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2D3748),
                ),
              ),
            ),
            if (prestataires.isNotEmpty) _buildSortDropdown(),
          ],
        ),
        SizedBox(height: 12),
        if (_userLatitude != null && _userLongitude != null)
          Row(
            children: [
              FilterChip(
                label: Text('📍 Proches de moi'),
                selected: _showNearbyOnly,
                onSelected: (selected) {
                  setState(() {
                    _showNearbyOnly = selected;
                  });
                },
              ),
              SizedBox(width: 8),
              if (_showNearbyOnly)
                Chip(
                  label: Text('Dans 10 km'),
                  backgroundColor: Color(0xFF00C897).withOpacity(0.1),
                ),
            ],
          ),
        SizedBox(height: 12),
        _buildCategoryFilter(),
      ],
    );
  }

  Widget _buildSortDropdown() {
    return PopupMenuButton<String>(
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
      ],
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.sort, size: 16, color: Colors.grey[600]),
            SizedBox(width: 4),
            Text('Trier'),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    final categories = ['Tous', 'Ménage', 'Plomberie', 'Électricité', 'Jardinage', 'Déménagement', 'Cours'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          return Padding(
            padding: EdgeInsets.only(right: 8),
            child: ChoiceChip(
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

  Widget _buildPrestatairesList(PrestatairesProvider provider, List<UserModel> prestataires) {
    if (provider.isLoading) {
      return _buildLoadingSection();
    }

    if (prestataires.isEmpty) {
      return _buildEmptySection(provider);
    }

    return Column(
      children: [
        SizedBox(height: 16),
        ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: prestataires.length,
          itemBuilder: (context, index) {
            return PrestataireCard(
              prestataire: prestataires[index],
              userLatitude: _userLatitude,
              userLongitude: _userLongitude,
              onTap: () {
                _showPrestataireDetails(prestataires[index]);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildLoadingSection() {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Chargement des prestataires...'),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySection(PrestatairesProvider provider) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
          SizedBox(height: 16),
          Text(
            _searchController.text.isEmpty && _selectedCategory == 'Tous'
                ? provider.hasData
                ? 'Aucun prestataire disponible'
                : 'Impossible de charger les prestataires'
                : 'Aucun résultat trouvé',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          if (_searchController.text.isNotEmpty || _selectedCategory != 'Tous')
            TextButton(
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _selectedCategory = 'Tous';
                });
              },
              child: Text('Réinitialiser les filtres'),
            ),
          if (!provider.hasData && provider.error.isEmpty)
            TextButton(
              onPressed: () => provider.refreshPrestataires(),
              child: Text('Réessayer le chargement'),
            ),
        ],
      ),
    );
  }

  void _showPrestataireDetails(UserModel prestataire) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(prestataire.fullName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (prestataire.avatarUrl != null)
                CircleAvatar(
                  backgroundImage: NetworkImage(prestataire.avatarUrl!),
                  radius: 40,
                ),
              SizedBox(height: 16),
              Text('Description:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(prestataire.description ?? "Non renseignée"),
              SizedBox(height: 12),
              Text('Services:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(prestataire.serviceCategories?.join(", ") ?? "Non renseignés"),
              SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 20),
                  SizedBox(width: 8),
                  Text('Note: ${prestataire.rating ?? "Non noté"}'),
                ],
              ),
              SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.work, color: Colors.blue, size: 20),
                  SizedBox(width: 8),
                  Text('Missions complétées: ${prestataire.completedJobs ?? 0}'),
                ],
              ),
              SizedBox(height: 8),
              if (prestataire.hourlyRate != null)
                Row(
                  children: [
                    Icon(Icons.access_time, color: Colors.green, size: 20),
                    SizedBox(width: 8),
                    Text('Tarif horaire: ${prestataire.hourlyRate} TND/h'),
                  ],
                ),
              SizedBox(height: 8),
              if (prestataire.fixedRate != null)
                Row(
                  children: [
                    Icon(Icons.attach_money, color: Colors.green, size: 20),
                    SizedBox(width: 8),
                    Text('Forfait: ${prestataire.fixedRate} TND'),
                  ],
                ),
              if (prestataire.latitude != null && prestataire.longitude != null && _userLatitude != null && _userLongitude != null)
                Row(
                  children: [
                    Icon(Icons.location_on, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Distance: ${LocationService.calculateDistance(_userLatitude!, _userLongitude!, prestataire.latitude!, prestataire.longitude!).toStringAsFixed(1)} km'),
                  ],
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Fermer'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Fermer la boîte de dialogue
              _navigateToBookingPage(prestataire);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF0066CC),
            ),
            child: Text('Réserver'),
          ),
        ],
      ),
    );
  }

  void _navigateToBookingPage(UserModel prestataire) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateBookingPage(prestataire: prestataire),
      ),
    );
  }

  List<UserModel> _filterAndSortPrestataires(List<UserModel> prestataires) {
    List<UserModel> filtered = List.from(prestataires);

    if (_selectedCategory != 'Tous') {
      filtered = filtered.where((prestataire) {
        return prestataire.serviceCategories?.any((service) =>
            service.toLowerCase().contains(_selectedCategory.toLowerCase())) ?? false;
      }).toList();
    }

    if (_searchController.text.isNotEmpty) {
      filtered = filtered.where((prestataire) {
        return prestataire.fullName.toLowerCase().contains(_searchController.text.toLowerCase()) ||
            prestataire.description!.toLowerCase().contains(_searchController.text.toLowerCase()) ?? false ||
            prestataire.serviceCategories!.any((service) =>
                service.toLowerCase().contains(_searchController.text.toLowerCase())) ?? false;
      }).toList();
    }

    if (_showNearbyOnly && _userLatitude != null && _userLongitude != null) {
      filtered = filtered.where((prestataire) {
        if (prestataire.latitude == null || prestataire.longitude == null) {
          return false;
        }
        final distance = LocationService.calculateDistance(
          _userLatitude!, _userLongitude!,
          prestataire.latitude!, prestataire.longitude!,
        );
        return distance <= 10.0;
      }).toList();

      filtered.sort((a, b) {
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
    } else {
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
      }
    }

    return filtered;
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
                  'Bonjour, ${user?.fullName ?? 'Utilisateur'} !',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  user?.type == UserType.CLIENT
                      ? 'Trouvez le service parfait pour vos besoins'
                      : 'Gérez vos services et développez votre activité',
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
              Icons.home_work,
              color: Colors.white,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderHome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _buildStatCard('Demandes en attente', '5', Color(0xFF0066CC)),
            _buildStatCard('Services actifs', '3', Color(0xFF00C897)),
            _buildStatCard('Revenus du mois', '450 TND', Color(0xFFED8936)),
            _buildStatCard('Avis clients', '4.8/5', Color(0xFF9F7AEA)),
          ],
        ),
        SizedBox(height: 24),
        Text(
          'Actions rapides',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2D3748),
          ),
        ),
        SizedBox(height: 16),
        GridView.count(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _buildActionCard('Ajouter un service', Icons.add, Color(0xFF0066CC)),
            _buildActionCard('Voir mes demandes', Icons.request_page, Color(0xFF00C897)),
            _buildActionCard('Mes revenus', Icons.attach_money, Color(0xFFED8936)),
            _buildActionCard('Modifier profil', Icons.edit, Color(0xFF9F7AEA)),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Card(
      elevation: 2,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: color, width: 4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF718096),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: () {},
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 32),
              SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}