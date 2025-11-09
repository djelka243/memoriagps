import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

class PositionDetailPage extends StatelessWidget {
  final Map<String, dynamic> positionData;

  const PositionDetailPage({super.key, required this.positionData});

  Future<void> _sharePosition(BuildContext context, double lat, double lng, String nom, String description) async {
    final googleMapsLink = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    final text = StringBuffer();
    text.writeln(nom);
    if (description.isNotEmpty) text.writeln('\n$description');
    text.writeln('\nCoordonnées : $lat, $lng');
    text.writeln('\nVoir sur la carte : $googleMapsLink');

    try {
      await Share.share(text.toString(), subject: nom);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur partage : $e')),
        );
      }
    }
  }

  Future<void> _openDirections(BuildContext context, double lat, double lng) async {
    final googleMapsApp = Uri.parse('comgooglemaps://?daddr=$lat,$lng&directionsmode=driving');
    final appleMapsApp = Uri.parse('maps://?daddr=$lat,$lng');
    final webUrl = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving');

    try {
      if (await canLaunchUrl(googleMapsApp)) {
        await launchUrl(googleMapsApp, mode: LaunchMode.externalApplication);
        return;
      }
      if (await canLaunchUrl(appleMapsApp)) {
        await launchUrl(appleMapsApp, mode: LaunchMode.externalApplication);
        return;
      }
      if (await canLaunchUrl(webUrl)) {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
        return;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible d’ouvrir l’application de cartographie.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l’ouverture de l’itinéraire : $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Helper pour parser les coordonnées
    double parseToDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is double) return v;
      if (v is int) return v.toDouble();
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    final double latitude = parseToDouble(positionData['latitude']);
    final double longitude = parseToDouble(positionData['longitude']);
    final String nom = (positionData['nom'] ?? 'Sans nom').toString();
    final String description = (positionData['description'] ?? '').toString();
    final String uid = (positionData['uid'] ?? '').toString();

    // Date (Timestamp ou DateTime)
    DateTime? date;
    final rawDate = positionData['date'];
    try {
      if (rawDate == null) {
        date = null;
      } else if (rawDate is DateTime) {
        date = rawDate;
      } else {
        date = (rawDate as dynamic).toDate();
      }
    } catch (_) {
      date = null;
    }

    final LatLng position = LatLng(latitude, longitude);

    final primary = Theme.of(context).primaryColor;
    final primaryLight = Color.fromRGBO(primary.red, primary.green, primary.blue, 0.1);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Colors.grey[800],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'map_${positionData['id'] ?? nom}',
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: position,
                        zoom: 15,
                      ),
                      markers: {
                        Marker(
                          markerId: const MarkerId('position'),
                          position: position,
                          infoWindow: InfoWindow(title: nom, snippet: description),
                        ),
                      },
                      zoomControlsEnabled: false,
                      myLocationButtonEnabled: false,
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 100,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color.fromRGBO(0, 0, 0, 0.3)],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(color: Colors.grey[50]),
              child: Column(
                children: [
                  Transform.translate(
                    offset: const Offset(0, -20),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.1), blurRadius: 20, offset: const Offset(0, 10)),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: primaryLight, borderRadius: BorderRadius.circular(12)),
                                  child: Icon(Icons.place, color: primary, size: 28),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(nom, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: -0.5)),
                                      const SizedBox(height: 4),
                                      Text('Position enregistrée', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              Text('Description', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[700])),
                              const SizedBox(height: 8),
                              Text(description, style: TextStyle(fontSize: 16, color: Colors.grey[800], height: 1.5)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[300]!)),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.my_location, color: primary, size: 20),
                                const SizedBox(width: 8),
                                Text('Coordonnées GPS', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[800])),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildCoordinateRow(icon: Icons.north, label: 'Latitude', value: latitude.toStringAsFixed(6), context: context),
                            const SizedBox(height: 12),
                            _buildCoordinateRow(icon: Icons.east, label: 'Longitude', value: longitude.toStringAsFixed(6), context: context),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey[300]!)),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.info_outline, color: primary, size: 20),
                                const SizedBox(width: 8),
                                Text('Informations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.grey[800])),
                              ],
                            ),
                            const SizedBox(height: 16),
                            FutureBuilder<DocumentSnapshot>(
                              future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return _buildInfoRow(icon: Icons.person_outline, label: 'Ajouté par', value: 'Chargement...');
                                }
                                if (!snapshot.data!.exists) {
                                  return _buildInfoRow(icon: Icons.person_outline, label: 'Ajouté par', value: 'Utilisateur inconnu');
                                }
                                final data = snapshot.data!.data() as Map<String, dynamic>;
                                final nomComplet = '${data['prenom'] ?? ''} ${data['nom'] ?? ''}'.trim();
                                return _buildInfoRow(icon: Icons.person_outline, label: 'Ajouté par', value: nomComplet.isNotEmpty ? nomComplet : 'Utilisateur inconnu');
                              },
                            ),

                            const SizedBox(height: 12),
                            _buildInfoRow(
                              icon: Icons.calendar_today_outlined,
                              label: 'Date d\'ajout',
                              value: date != null ? "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}" : "Date inconnue",
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _sharePosition(context, latitude, longitude, nom, description),
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('Partager'),
                            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), side: BorderSide(color: Colors.grey[300]!)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _openDirections(context, latitude, longitude),
                            icon: const Icon(Icons.directions),
                            label: const Text('Itinéraire'),
                            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 2),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoordinateRow({
    required IconData icon,
    required String label,
    required String value,
    required BuildContext context,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 16, color: Colors.grey[600]),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontFamily: 'monospace')),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 16, color: Colors.grey[600]),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500), maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}
