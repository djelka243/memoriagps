import 'package:flutter/material.dart';
import 'menu/carte.dart' as menu_carte;
import 'menu/profile.dart' as menu_profile;
import 'menu/home.dart' as menu_home;
import 'package:geoken/controllers/firebaseApi.dart';
import 'package:get_storage/get_storage.dart';


class Accueil extends StatefulWidget {
  const Accueil({super.key});

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  int _selectedIndex = 0;
  bool _notificationPermissionAsked = false;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }



  @override
  void initState() {
    super.initState();
    // Demander la permission après un court délai pour une meilleure UX
    Future.delayed(const Duration(seconds: 2), () {
      _checkAndRequestNotificationPermission();
    });
  }
  Future<void> _checkAndRequestNotificationPermission() async {
    final storage = GetStorage();

    // Vérifier d'abord si les services sont disponibles
    final firebaseApi = FirebaseApi();
    final isAvailable = await firebaseApi.isGooglePlayServicesAvailable();

    if (!isAvailable) {
      print('⚠️ Google Play Services non disponible, notifications désactivées');
      storage.write('notification_permission_asked', true);
      storage.write('notification_permission_declined', true);
      storage.write('gps_not_available', true);
      return; // Ne pas demander la permission
    }

    // Vérifier si on a déjà demandé la permission
    final hasAsked = storage.read('notification_permission_asked') ?? false;

    if (!hasAsked && mounted) {
      setState(() {
        _notificationPermissionAsked = true;
      });

      // Afficher un dialogue explicatif avant de demander la permission
      _showNotificationPermissionDialog();
    }
  }

  void _showNotificationPermissionDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.notifications_active,
                  color: Theme.of(context).primaryColor,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Restez informé des nouvelles positions partagées et des mises à jour importantes.',
                style: TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    _buildBenefitRow(
                      Icons.location_on,
                      'Nouvelles positions à proximité',
                    ),
                    const SizedBox(height: 8),
                    _buildBenefitRow(
                      Icons.group,
                      'Activités de votre communauté',
                    ),
                    const SizedBox(height: 8),
                    _buildBenefitRow(
                      Icons.update,
                      'Mises à jour importantes',
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _savePermissionChoice(declined: true);
              },
              child: Text(
                'Plus tard',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _requestNotificationPermission();
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Activer',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBenefitRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  Future<void> _requestNotificationPermission() async {
    try {
      // Vérifier d'abord si les services sont disponibles
      final firebaseApi = FirebaseApi();
      final isAvailable = await firebaseApi.isGooglePlayServicesAvailable();

      if (!isAvailable) {
        if (mounted) {
          _showGooglePlayServicesDialog();
        }
        _savePermissionChoice(declined: true);
        return;
      }

      // Initialiser les notifications
      await firebaseApi.initNotification();
      _savePermissionChoice(declined: false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Notifications activées avec succès'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      print('Erreur lors de l\'activation des notifications: $e');
      if (mounted) {
        String message = 'Les notifications ne sont pas disponibles actuellement';

        // Message plus spécifique selon l'erreur
        if (e.toString().contains('Google Play Services')) {
          message = 'Les Google Play Services sont requis pour les notifications';
        } else if (e.toString().contains('Permission')) {
          message = 'Permission de notification refusée';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(message)),
              ],
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
      _savePermissionChoice(declined: true);
    }
  }

  void _showGooglePlayServicesDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Service indisponible',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Les Google Play Services ne sont pas disponibles sur cet appareil.',
                style: TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 20, color: Colors.blue[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'Solutions possibles :',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text('• Installez les Google Play Services'),
                    const Text('• Mettez à jour Google Play Services'),
                    const Text('• Redémarrez votre appareil'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'L\'application fonctionnera normalement sans les notifications.',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Compris'),
            ),
          ],
        );
      },
    );
  }

  void _savePermissionChoice({required bool declined}) {
    final storage = GetStorage();
    storage.write('notification_permission_asked', true);
    storage.write('notification_permission_declined', declined);
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          menu_home.HomePage(),
          menu_carte.Carte(),
          menu_profile.Profile(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: Color(0xFF3f5ff2),
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: "Accueil",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: "Carte",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: "Profil",
          ),
        ],
      ),
    );
  }
}
