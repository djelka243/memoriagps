import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_storage/firebase_storage.dart';

class Utils {
  static const String ST_USER_KEY = 'USER_KEY';
  static const String ST_TOKEN_KEY = 'TOKEN_KEY';
  static const String ST_LANGUAGE_KEY = 'LANGUAGE_KEY';


  static afficherSnack(BuildContext context, String msg,[Color color = Colors.red]) {
    final scaffold = ScaffoldMessenger.of(context);
    var snackbar = SnackBar(
      backgroundColor: color,
      content: Text(msg),
    );
    scaffold.showSnackBar(snackbar);
  }
  static lancerChargementDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
            content: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Traitement en cours..."),
                SizedBox(height: 12.0),
                CircularProgressIndicator(),
              ],
            ));
      },
    );
  }
  static closeKeyboard(BuildContext context) {
    FocusScopeNode currentFocus = FocusScope.of(context);

    if (!currentFocus.hasPrimaryFocus) {
      currentFocus.unfocus();
    }
  }
  static parseDateOfBirth(String dateOfBirth, locale) {
    var lang;
    if(locale == "Français"){
      lang ="fr_FR";
    }else{
      lang ="en_EN";
    }
    DateTime dateTime = DateTime.parse(dateOfBirth);
    String formattedDate = DateFormat('dd MMMM yyyy', lang).format(dateTime);
    return formattedDate;
  }
  static Future<void> downloadDocument(BuildContext context, String documentPath) async {
    // Vérifier et demander les permissions nécessaires
    PermissionStatus storageStatus = await Permission.storage.status;
    PermissionStatus manageExternalStorageStatus = await Permission.manageExternalStorage.status;

    if (!storageStatus.isGranted) {
      storageStatus = await Permission.storage.request();
    }

    // Pour Android 11 et supérieur
    if (Platform.isAndroid) {
      if (await deviceAndroidVersion() >= 30 && !manageExternalStorageStatus.isGranted) {
        manageExternalStorageStatus = await Permission.manageExternalStorage.request();
      }
    }

    if (storageStatus.isGranted &&
        (Platform.isIOS || await deviceAndroidVersion() < 30 || manageExternalStorageStatus.isGranted)) {
      try {
        // Référence du fichier dans Firebase Storage
        Reference ref = FirebaseStorage.instance.ref().child(documentPath);

        // Obtenir l'URL du fichier
        String url = await ref.getDownloadURL();
        print('URL du fichier: $url');

        // Obtenir le répertoire de téléchargement
        Directory? directory = await getExternalStorageDirectory();
        String downloadPath = directory?.path ?? '/storage/emulated/0/Download';

        // Démarrer le téléchargement
        final taskId = await FlutterDownloader.enqueue(
          url: url,
          savedDir: downloadPath,
          fileName: '${documentPath.split('/').last}.pdf',
          showNotification: true,
          openFileFromNotification: true,
        );

        print('Téléchargement commencé avec l\'ID de tâche: $taskId');

        // Attendre que le téléchargement soit terminé
        FlutterDownloader.registerCallback((id, status, progress) {
          if (id == taskId && status == DownloadTaskStatus.complete) {
            // Ouvrir le fichier après le téléchargement
            String filePath = '$downloadPath/${documentPath.split('/').last}.pdf';
           // OpenFile.open(filePath);
          }
        });
      } catch (e) {
        print('Erreur lors du téléchargement: $e');
        afficherSnack(context, 'Erreur lors du téléchargement: $e');
      }
    } else {
      print('Permissions de stockage non accordées');
      afficherSnack(context, "Permissions de stockage non accordées");
    }
  }
  static Future<int> deviceAndroidVersion() async {
    if (Platform.isAndroid) {
      var androidInfo = await DeviceInfoPlugin().androidInfo;
      return androidInfo.version.sdkInt;
    }
    return 0; // Retourne 0 pour les appareils non-Android
  }
  static Future<void> showPermissionDialog(BuildContext context) async {
    await showDialog(
      context: context, // Assurez-vous d'avoir accès au contexte
      builder: (BuildContext context) =>
          AlertDialog(
            title: Text('Permissions requises'),
            content: Text(
                'Cette application nécessite l\'accès au stockage pour télécharger des documents. Veuillez accorder les permissions dans les paramètres de l\'application.'),
            actions: <Widget>[
              TextButton(
                child: Text('Ouvrir les paramètres'),
                onPressed: () {
                  openAppSettings();
                  Navigator.of(context).pop();
                },
              ),
              TextButton(
                child: Text('Annuler'),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
    );
  }



}