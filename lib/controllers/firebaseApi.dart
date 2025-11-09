import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

class FirebaseApi {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  // Vérifier si les services Google Play sont disponibles
  Future<bool> isGooglePlayServicesAvailable() async {
    try {
      if (!Platform.isAndroid) return false;

      // Essayer d'obtenir un token avec un timeout court
      final token = await _firebaseMessaging.getToken().timeout(
        const Duration(seconds: 3),
        onTimeout: () => null,
      );

      return token != null;
    } catch (e) {
      print('Google Play Services non disponibles: $e');
      return false;
    }
  }

  Future<void> initNotification() async {
    try {
      // Vérifier d'abord si les services sont disponibles
      final isAvailable = await isGooglePlayServicesAvailable();

      if (!isAvailable) {
        throw Exception(
            'Les Google Play Services ne sont pas disponibles sur cet appareil. '
                'Les notifications ne peuvent pas être activées.'
        );
      }

      // Demander la permission pour les notifications
      NotificationSettings settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        print('❌ Permission de notification refusée par l\'utilisateur');
        throw Exception('Permission de notification refusée');
      }

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('✅ Permission de notification accordée');
      } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
        print('⚠️ Permission de notification provisoire');
      }

      // Obtenir le token FCM
      final fCMToken = await _firebaseMessaging.getToken().timeout(
        const Duration(seconds: 10),
        onTimeout: () => null,
      );

      if (fCMToken != null) {
        print('✅ Token FCM obtenu: ${fCMToken.substring(0, 20)}...');
        // Vous pouvez sauvegarder le token dans Firestore si nécessaire
      } else {
        throw Exception('Impossible d\'obtenir le token FCM');
      }

      // Configurer les handlers de messages
      _setupMessageHandlers();

    } catch (e) {
      print('❌ Erreur lors de l\'initialisation des notifications: $e');
      rethrow;
    }
  }

  void _setupMessageHandlers() {
    // Message reçu quand l'app est en foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('📩 Message reçu en foreground: ${message.notification?.title}');
      if (message.notification != null) {
        print('Titre: ${message.notification!.title}');
        print('Corps: ${message.notification!.body}');
      }
    });

    // Message cliqué quand l'app est en background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('📱 Notification cliquée (app en background)');
      _handleMessage(message);
    });

    // Vérifier si l'app a été ouverte depuis une notification
    _checkInitialMessage();
  }

  Future<void> _checkInitialMessage() async {
    RemoteMessage? initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      print('🚀 App ouverte depuis une notification');
      _handleMessage(initialMessage);
    }
  }

  void _handleMessage(RemoteMessage message) {
    print('Traitement du message: ${message.data}');
    // Ajoutez ici la logique de navigation ou autre
  }

  // Méthode pour s'abonner à un topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      print('✅ Abonné au topic: $topic');
    } catch (e) {
      print('❌ Erreur lors de l\'abonnement au topic $topic: $e');
    }
  }

  // Méthode pour se désabonner d'un topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      print('✅ Désabonné du topic: $topic');
    } catch (e) {
      print('❌ Erreur lors du désabonnement du topic $topic: $e');
    }
  }
}

// Handler pour les messages en background (doit être une fonction top-level)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('📬 Message reçu en background: ${message.messageId}');
}