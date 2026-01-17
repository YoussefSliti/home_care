import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart'; // ✅ Ajouter cette importation

import '../../../data/models/user_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/providers/prestataires_provider.dart';
import '../providers/bookings_provider.dart';
import '../../../data/models/booking_model.dart';

class CreateBookingPage extends StatefulWidget {
  final UserModel? prestataire;

  const CreateBookingPage({Key? key, this.prestataire}) : super(key: key);

  @override
  _CreateBookingPageState createState() => _CreateBookingPageState();
}

class _CreateBookingPageState extends State<CreateBookingPage> {
  final _formKey = GlobalKey<FormState>();
  final _serviceTitleController = TextEditingController();
  final _serviceDescriptionController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final Uuid _uuid = Uuid(); // ✅ Créer une instance de Uuid

  UserModel? _selectedPrestataire;
  DateTime _selectedDate = DateTime.now().add(Duration(days: 1));

  late String _selectedTimeSlot;
  bool _isHourly = true;
  int _hours = 1;
  double _amount = 0.0;

  final List<String> _timeSlots = [
    '08:00 - 10:00',
    '09:00 - 12:00',
    '10:00 - 12:00',
    '14:00 - 16:00',
    '16:00 - 18:00',
    '18:00 - 20:00',
  ];

  @override
  void initState() {
    super.initState();
    _selectedPrestataire = widget.prestataire;

    const desiredDefault = '09:00 - 12:00';
    _selectedTimeSlot = _timeSlots.contains(desiredDefault) ? desiredDefault : _timeSlots.first;

    _calculateAmount();
  }

  void _calculateAmount() {
    if (_selectedPrestataire != null) {
      if (_isHourly) {
        _amount = (_selectedPrestataire!.hourlyRate ?? 0) * _hours;
      } else {
        _amount = _selectedPrestataire!.fixedRate ?? 0;
      }
    } else {
      _amount = 0.0;
    }
    setState(() {});
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _submitBooking() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    // Vérifier que l'utilisateur est connecté
    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: Vous devez être connecté pour créer une réservation')),
      );
      return;
    }

    if (_formKey.currentState?.validate() ?? false && _selectedPrestataire != null) {
      final bookingsProvider = Provider.of<BookingsProvider>(context, listen: false);

      // ✅ CORRECTION: Utiliser UUID au lieu de millisecondsSinceEpoch
      final booking = BookingModel(
        id: _uuid.v4(), // ✅ Générer un UUID valide
        clientId: authProvider.user!.id,
        clientName: authProvider.user!.fullName,
        clientPhone: authProvider.user!.phone ?? '',
        prestataireId: _selectedPrestataire!.id,
        prestataireName: _selectedPrestataire!.fullName,
        prestataireAvatar: _selectedPrestataire!.avatarUrl ?? '',
        serviceTitle: _serviceTitleController.text,
        serviceDescription: _serviceDescriptionController.text,
        amount: _amount,
        bookingDate: _selectedDate,
        timeSlot: _selectedTimeSlot,
        address: _addressController.text,
        city: authProvider.user!.city ?? 'Tunis',
        status: BookingStatus.PENDING,
        createdAt: DateTime.now(),
        isHourly: _isHourly,
        hours: _isHourly ? _hours : null,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );

      final success = await bookingsProvider.createBooking(booking);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Réservation créée avec succès!')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${bookingsProvider.error}')),
        );
      }
    } else if (_selectedPrestataire == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Veuillez choisir un prestataire')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final prestatairesProvider = Provider.of<PrestatairesProvider>(context);

    // S'assurer que _selectedPrestataire est toujours valide
    if (_selectedPrestataire != null &&
        prestatairesProvider.prestataires.isNotEmpty &&
        !prestatairesProvider.prestataires.any((p) => p.id == _selectedPrestataire!.id)) {
      // Réinitialiser si le prestataire n'est plus dans la liste
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _selectedPrestataire = null;
            _calculateAmount();
          });
        }
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Nouvelle Réservation'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPrestataireSection(prestatairesProvider),
              SizedBox(height: 20),
              _buildServiceSection(),
              SizedBox(height: 20),
              _buildDateTimeSection(),
              SizedBox(height: 20),
              _buildAddressSection(),
              SizedBox(height: 20),
              _buildNotesSection(),
              SizedBox(height: 20),
              _buildSummarySection(),
              SizedBox(height: 30),
              _buildSubmitButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrestataireSection(PrestatairesProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Prestataire',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 8),
        if (_selectedPrestataire != null)
          _buildPrestataireCard(_selectedPrestataire!)
        else
          _buildPrestataireDropdown(provider),
      ],
    );
  }

  Widget _buildPrestataireDropdown(PrestatairesProvider provider) {
    if (provider.prestataires.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Aucun prestataire disponible pour le moment.'),
          SizedBox(height: 8),
          ElevatedButton(
            onPressed: () {
              provider.loadPrestataires?.call();
            },
            child: Text('Rafraîchir'),
          ),
        ],
      );
    }

    // S'assurer que _selectedPrestataire est dans la liste, sinon utiliser null
    final validSelectedPrestataire = _selectedPrestataire != null &&
        provider.prestataires.any((p) => p.id == _selectedPrestataire!.id)
        ? _selectedPrestataire
        : null;

    return DropdownButtonFormField<UserModel>(
      value: validSelectedPrestataire,
      decoration: InputDecoration(
        labelText: 'Choisir un prestataire',
        border: OutlineInputBorder(),
      ),
      items: provider.prestataires.map((prestataire) {
        return DropdownMenuItem<UserModel>(
          value: prestataire,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: prestataire.avatarUrl != null && prestataire.avatarUrl!.isNotEmpty
                    ? NetworkImage(prestataire.avatarUrl!)
                    : null,
                child: prestataire.avatarUrl == null || prestataire.avatarUrl!.isEmpty
                    ? Icon(Icons.person)
                    : null,
              ),
              SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      prestataire.fullName.isNotEmpty ? prestataire.fullName : 'Nom non disponible',
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${prestataire.hourlyRate?.toStringAsFixed(0) ?? '0'} TND/h',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
      onChanged: (prestataire) {
        if (prestataire != null) {
          setState(() {
            _selectedPrestataire = prestataire;
            _calculateAmount();
          });
        }
      },
      validator: (value) => value == null ? 'Veuillez choisir un prestataire' : null,
    );
  }

  Widget _buildPrestataireCard(UserModel prestataire) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundImage: prestataire.avatarUrl != null && prestataire.avatarUrl!.isNotEmpty
                  ? NetworkImage(prestataire.avatarUrl!)
                  : null,
              child: prestataire.avatarUrl == null || prestataire.avatarUrl!.isEmpty
                  ? Icon(Icons.person)
                  : null,
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    prestataire.fullName.isNotEmpty ? prestataire.fullName : 'Nom non disponible',
                    style: TextStyle(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (prestataire.rating != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.star, size: 16, color: Colors.amber),
                        SizedBox(width: 4),
                        Text(prestataire.rating!.toStringAsFixed(1)),
                      ],
                    ),
                  Text(
                    '${prestataire.hourlyRate?.toStringAsFixed(0) ?? '0'} TND/h • ${prestataire.fixedRate?.toStringAsFixed(0) ?? '0'} TND fixe',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.edit),
              onPressed: () {
                setState(() {
                  _selectedPrestataire = null;
                  _calculateAmount();
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Détails du service', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 12),
        TextFormField(
          controller: _serviceTitleController,
          decoration: InputDecoration(labelText: 'Titre du service', border: OutlineInputBorder()),
          validator: (value) => value?.isEmpty ?? true ? 'Veuillez entrer un titre' : null,
        ),
        SizedBox(height: 12),
        TextFormField(
          controller: _serviceDescriptionController,
          decoration: InputDecoration(labelText: 'Description détaillée', border: OutlineInputBorder()),
          maxLines: 3,
          validator: (value) => value?.isEmpty ?? true ? 'Veuillez entrer une description' : null,
        ),
        SizedBox(height: 12),
        Row(
          children: [
            Flexible(
              child: Text('Type de tarification:'),
            ),
            ToggleButtons(
              isSelected: [_isHourly, !_isHourly],
              onPressed: (index) {
                setState(() {
                  _isHourly = index == 0;
                  _calculateAmount();
                });
              },
              children: [
                Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('À l\'heure')),
                Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Forfait')),
              ],
            ),
          ],
        ),
        if (_isHourly) ...[
          SizedBox(height: 12),
          Row(
            children: [
              Text('Nombre d\'heures:'),
              SizedBox(width: 12),
              DropdownButton<int>(
                value: _hours,
                items: [1, 2, 3, 4, 5, 6, 7, 8].map((hour) {
                  return DropdownMenuItem<int>(
                    value: hour,
                    child: Text('$hour heure${hour > 1 ? 's' : ''}'),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _hours = value;
                      _calculateAmount();
                    });
                  }
                },
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildDateTimeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Date et heure', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _selectDate(context),
                child: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedTimeSlot,
                decoration: InputDecoration(labelText: 'Créneau horaire', border: OutlineInputBorder()),
                items: _timeSlots.map((slot) {
                  return DropdownMenuItem<String>(
                    value: slot,
                    child: Text(slot),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedTimeSlot = value;
                  });
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAddressSection() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userAddress = authProvider.user?.address;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Adresse', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 12),
        TextFormField(
          controller: _addressController,
          decoration: InputDecoration(
            labelText: 'Adresse complète',
            hintText: userAddress ?? '123 Rue de la République, Tunis',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
          validator: (value) => value?.isEmpty ?? true ? 'Veuillez entrer une adresse' : null,
        ),
      ],
    );
  }

  Widget _buildNotesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Notes supplémentaires', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        TextFormField(
          controller: _notesController,
          decoration: InputDecoration(hintText: 'Informations supplémentaires pour le prestataire...', border: OutlineInputBorder()),
          maxLines: 3,
        ),
      ],
    );
  }

  Widget _buildSummarySection() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Résumé', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            _buildSummaryItem('Prestataire', _selectedPrestataire?.fullName ?? 'Non sélectionné'),
            _buildSummaryItem('Service', _serviceTitleController.text),
            _buildSummaryItem('Date', DateFormat('dd/MM/yyyy').format(_selectedDate)),
            _buildSummaryItem('Heure', _selectedTimeSlot),
            _buildSummaryItem('Durée', _isHourly ? '$_hours heure${_hours > 1 ? 's' : ''}' : 'Forfait'),
            Divider(),
            _buildSummaryItem('Montant total', '${_amount.toStringAsFixed(2)} TND', isBold: true, valueColor: Colors.green),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: Colors.grey[700])),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: valueColor ?? Colors.grey[800])),
        ],
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _submitBooking,
        style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 16), backgroundColor: Color(0xFF0066CC)),
        child: Text('Confirmer la réservation', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  @override
  void dispose() {
    _serviceTitleController.dispose();
    _serviceDescriptionController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}