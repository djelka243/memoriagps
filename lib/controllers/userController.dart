import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';

import '../models/userModel.dart';
import '../utils.dart';


class UserController extends ChangeNotifier{

  String? token;
  UserModel user = UserModel();
  GetStorage stockage = GetStorage();
  String? langue;


  storeUser(Map<String, dynamic> data) {
    user = UserModel.fromJson(data);
    stockage.write(Utils.ST_USER_KEY, data);
    // Eviter de notifier pendant le build : déclencher après le frame courant
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        notifyListeners();
      } catch (_) {}
    });
  }

  UserModel? readLocalUser() {
    var local = stockage.read(Utils.ST_USER_KEY) as Map<String, dynamic>?;
    if (local != null) {
      user = UserModel.fromJson(local);
      // Notifier après le frame pour que les listeners (ex: GoRouter) puissent réagir
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          notifyListeners();
        } catch (_) {}
      });
    }
    return null;
  }

  storeToken(String data) {
    token = data;
    stockage.write(Utils.ST_TOKEN_KEY, data);
  }

  readLocalToken() {
    var local = stockage.read(Utils.ST_TOKEN_KEY) as String?;
    if (local != null) {
      token = local;
    }
  }

  /// Enregistrer un nouvel utilisateur: créé l'utilisateur Firebase Auth
  /// puis stocke le profil (nom, prenom, postnom, date, genre, mail, uid) dans Firestore
  /// et localement via `storeUser`.
  Future<void> register({
    required String email,
    required String password,
    required Map<String, dynamic> profile,
  }) async {
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final uid = cred.user?.uid;
      if (uid == null) throw 'Impossible de récupérer l\'uid du nouvel utilisateur';

      // Ajouter l'uid et le mail au profil
      profile['uid'] = uid;
      profile['mail'] = email;

      // Stocker le profil dans Firestore
      await FirebaseFirestore.instance.collection('users').doc(uid).set(profile);

      // Stocker localement + notifier (storeUser gère le stockage local et la notification différée)
      storeUser(profile);
      storeToken(uid);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw 'Cet email est déjà utilisé.';
      } else if (e.code == 'invalid-email') {
        throw 'Email invalide.';
      } else if (e.code == 'weak-password') {
        throw 'Mot de passe trop faible (>= 6 caractères requis).';
      } else {
        throw 'Erreur lors de la création du compte : ${e.message ?? e.code}';
      }
    } catch (e) {
      rethrow;
    }
  }

  signIn(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Notifier après le frame pour éviter des rebuilds synchrones
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          notifyListeners();
        } catch (_) {}
      });
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        throw 'Utilisateur non trouvé';
      } else if (e.code == 'wrong-password') {
        throw 'Mot de passe incorrect';
      } else if (e.code == 'invalid-credential') {
        throw 'Les identifiants de connexion sont incorrects';
      } else if (e.code == 'too-many-requests') {
        throw 'Trop de tentatives de connexion. Réessayez ultérieurement.';
      } else if (e.code == 'network-request-failed') {
        throw 'Une erreur réseau (telle qu\'un délai d\'attente, une connexion interrompue ou inaccessible) s\'est produite.';
      } else if (e.code == 'unknown') {
        throw 'Une erreur interne s\'est produite';
      } else {
        throw 'Erreur inconnue';
      }
    }
  }

  void updateProfilePhoto(String url) {
    user.photo = url;
    print('depuis le controller: ${user.photo}');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        notifyListeners();
      } catch (_) {}
    });
  }

  Future resetPassword(String _email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: _email.trim());
    } on FirebaseAuthException catch (e) {
      print(e);
    }
  }


  Future<int> getAgentInterventionsCount(BuildContext context,  String agentUid) async {
    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('agent_intervention')
          .where('agent_uid', isEqualTo: agentUid)
          .get();
      return querySnapshot.docs.length;
    } catch (e) {
      Utils.afficherSnack(context, 'Erreur lors de la récupération des interventions', Colors.black);
      print("Erreur lors de la récupération des interventions: $e");
      return 0;
    }
  }

  Future<int> getAgentReportsCount(BuildContext context,  String agentUid) async {
    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('rapports_missions')
          .where('agent_uid', isEqualTo: agentUid)
          .get();
      return querySnapshot.docs.length;
    } catch (e) {
      Utils.afficherSnack(context, 'Erreur lors de la récupération du nombre des rapports', Colors.black);
      print("Erreur lors de la récupération du nombre des rapports: $e");
      return 0;
    }
  }



  logOut() async {
    await FirebaseAuth.instance.signOut();
    await GetStorage().remove(Utils.ST_USER_KEY);
    await GetStorage().remove(Utils.ST_TOKEN_KEY);
    user = UserModel();
    token = null;
  }


  storeLocalLang(String data) {
    langue = data;
    stockage.write(Utils.ST_LANGUAGE_KEY, data);
  }

  readLocalLang() {
    var local = stockage.read(Utils.ST_LANGUAGE_KEY) as String?;
    if (local != null) {
      langue = local;
    }
  }

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    final uid = user.uid;
    if (uid == null) throw 'Utilisateur non connecté';
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update(updates);

      // Mettre à jour l'objet local
      if (updates.containsKey('nom')) user.nom = updates['nom'];
      if (updates.containsKey('prenom')) user.prenom = updates['prenom'];
      if (updates.containsKey('postnom')) user.postnom = updates['postnom'];
      if (updates.containsKey('telephone')) user.telephone = updates['telephone'];
      if (updates.containsKey('date')) user.date = updates['date'];
      if (updates.containsKey('genre')) user.genre = updates['genre'];
      if (updates.containsKey('photo')) user.photo = updates['photo'];
      if (updates.containsKey('mail')) user.mail = updates['mail'];

      // Sauvegarder localement
      stockage.write(Utils.ST_USER_KEY, user.toJson());

      WidgetsBinding.instance.addPostFrameCallback((_) {
        try { notifyListeners(); } catch (_) {}
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.email == null) throw 'Utilisateur non connecté';
    try {
      final cred = EmailAuthProvider.credential(email: currentUser.email!, password: currentPassword);
      await currentUser.reauthenticateWithCredential(cred);
      await currentUser.updatePassword(newPassword);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password') {
        throw 'Mot de passe actuel incorrect';
      } else if (e.code == 'weak-password') {
        throw 'Nouveau mot de passe trop faible (>=6 caractères)';
      } else {
        throw 'Erreur lors du changement de mot de passe : ${e.message ?? e.code}';
      }
    } catch (e) {
      rethrow;
    }
  }

}