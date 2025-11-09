import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class Carte extends StatefulWidget {
  const Carte({super.key});

  @override
  State<Carte> createState() => _CarteState();
}

class _CarteState extends State<Carte> {
  GoogleMapController? _mapController;
  LatLng? _currentPosition;
  String? _selectedNom;
  String? _selectedDesc;
  String? _selectedUser;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _initMap();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  /// Initialisation de la position GPS de l'utilisateur
  Future<void> _initMap() async {
    await _getUserLocation();
    setState(() => _loading = false);
  }

  /// Récupérer la position actuelle de l'utilisateur
  Future<void> _getUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Veuillez activer la localisation')),
          );
        }
        // Position par défaut (Kinshasa par exemple)
        setState(() {
          _currentPosition = const LatLng(-4.3276, 15.3136);
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Permission de localisation refusée')),
            );
          }
          setState(() {
            _currentPosition = const LatLng(-4.3276, 15.3136);
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permission refusée définitivement. Activez-la dans les paramètres.'),
            ),
          );
        }
        setState(() {
          _currentPosition = const LatLng(-4.3276, 15.3136);
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
        });
      }
    } catch (e) {
      print('Erreur de localisation : $e');
      if (mounted) {
        setState(() {
          _currentPosition = const LatLng(-4.3276, 15.3136);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur de localisation : $e')),
        );
      }
    }
  }

  /// Recentrer la carte sur la position actuelle
  Future<void> _centerOnUser() async {
    if (_currentPosition == null || _mapController == null) return;
    _mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(_currentPosition!, 15),
    );
  }

  /// Charger le nom d'affichage de l'utilisateur depuis son UID
  Future<void> _loadUserDisplayName(dynamic userField) async {
    // Défaut si champ absent
    if (userField == null) {
      if (mounted) setState(() => _selectedUser = 'Inconnu');
      return;
    }

    // Si le champ contient déjà un nom lisible, on l'utilise
    if (userField is String && userField.trim().isNotEmpty && !RegExp(r'^[a-zA-Z0-9]{20,}$').hasMatch(userField)) {
      if (mounted) setState(() => _selectedUser = userField);
      return;
    }

    final uid = userField.toString();
    // On affiche un état intermédiaire
    if (mounted) setState(() => _selectedUser = 'Chargement...');

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        final prenom = (data['prenom'] ?? '').toString();
        final nom = (data['nom'] ?? '').toString();
        final display = ('$prenom $nom').trim();
        final fallback = (data['displayName'] ?? data['name'] ?? uid).toString();
        if (mounted) setState(() => _selectedUser = display.isNotEmpty ? display : fallback);
      } else {
        if (mounted) setState(() => _selectedUser = uid);
      }
    } catch (e) {
      print('Erreur récupération utilisateur $uid: $e');
      if (mounted) setState(() => _selectedUser = uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _currentPosition == null) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.grey[800],
        title: const Text(
          'Carte des positions',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Recharger',
            onPressed: () {
              setState(() {
                _selectedNom = null;
                _selectedDesc = null;
                _selectedUser = null;
              });
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          /// Google Map avec StreamBuilder pour temps réel
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('positions_publiques')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                      const SizedBox(height: 16),
                      Text(
                        'Erreur de chargement',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        snapshot.error.toString(),
                        style: TextStyle(color: Colors.grey[600]),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              Set<Marker> localMarkers = {};
              if (snapshot.hasData) {
                final docs = snapshot.data!.docs;
                for (var doc in docs) {
                  try {
                    final data = doc.data() as Map<String, dynamic>;
                    final lat = (data['latitude'] as num).toDouble();
                    final lng = (data['longitude'] as num).toDouble();
                    final nom = data['nom'] ?? '';
                    final description = data['description'] ?? '';
                    localMarkers.add(
                      Marker(
                        markerId: MarkerId(doc.id),
                        position: LatLng(lat, lng),
                        infoWindow: InfoWindow(title: nom, snippet: description),
                        onTap: () {
                          // Remplir toutes les infos sélectionnées depuis le document
                          setState(() {
                            _selectedNom = nom;
                            _selectedDesc = description;
                            _selectedUser = 'Chargement...';
                          });

                          // Récupérer le nom d'affichage si le champ user contient un uid
                          final userField = data['userName'] ?? data['user'] ?? data['userId'] ?? data['uid'];
                          _loadUserDisplayName(userField);
                        },
                        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
                      ),
                    );
                  } catch (e) {
                    print('Erreur création marker ${doc.id}: $e');
                  }
                }

                // Afficher le nombre de positions
                if (docs.isEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Aucune position enregistrée'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  });
                }
              }

              return Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _currentPosition!,
                      zoom: 13,
                    ),
                    markers: localMarkers,
                    myLocationEnabled: true,
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                  ),
                  // Badge avec le nombre de positions
                  Positioned(
                    top: 16,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Color.fromRGBO(0, 0, 0, 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.place,
                            color: Theme.of(context).primaryColor,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${localMarkers.length} position${localMarkers.length > 1 ? 's' : ''}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Colors.grey[800],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          /// Carte d'infos en bas quand un marker est sélectionné
          if (_selectedNom != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Color.fromRGBO(255, 0, 0, 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedNom ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (_selectedDesc != null && _selectedDesc!.isNotEmpty)
                                  Text(
                                    _selectedDesc!,
                                    style: TextStyle(
                                      color: Colors.grey[700],
                                      fontSize: 14,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.close, color: Colors.grey[400]),
                            onPressed: () {
                              setState(() {
                                _selectedNom = null;
                                _selectedDesc = null;
                                _selectedUser = null;
                              });
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Divider(color: Colors.grey[200]),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(Icons.person_outline, size: 16, color: Colors.grey[600]),
                          const SizedBox(width: 6),
                          Text(
                            'Partagé par : ${_selectedUser ?? 'Inconnu'}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),

      /// Bouton flottant pour recentrer sur la position actuelle
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'center',
            onPressed: _centerOnUser,
            backgroundColor: Colors.white,
            foregroundColor: Theme.of(context).primaryColor,
            elevation: 4,
            child: const Icon(Icons.my_location),
          ),
        ],
      ),
    );
  }
}