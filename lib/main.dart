import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:get_storage/get_storage.dart';
import 'package:provider/provider.dart';
import 'package:geoken/controllers/networkController.dart';
import 'package:geoken/controllers/userController.dart';
import 'package:geoken/offlineScreen.dart';
import 'package:geoken/views/login.dart';
import 'package:geoken/views/accueil.dart';
import 'errorApp.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );


  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.playIntegrity,
    appleProvider: AppleProvider.debug,
  );
  await GetStorage.init();
  await FlutterDownloader.initialize(
      debug: true,
      ignoreSsl: true
  );


  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
    runApp(ErrorApp(details: details));
  };


  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider<UserController>(create: (_) => UserController()),
      ChangeNotifierProvider(create: (_) => NetworkConnection()),
    ],
    child: MyApp(),
  ));
}

class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  var auth = FirebaseAuth.instance;
  var isLogin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userController = Provider.of<UserController>(context, listen: false);
      userController.readLocalUser();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<NetworkConnection, UserController>(
      builder: (context, connectionService, userController, child) {
        if (!connectionService.isConnected) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: OfflineScreen(),
          );
        }

        final loggedIn = (userController.user.uid != null && userController.user.uid!.isNotEmpty);

        return MaterialApp(
          title: 'Memoria GPS',
          debugShowCheckedModeBanner: false,
          home: loggedIn ? const Accueil() : Signin(),
        );
      },
    );
  }

  @override
  void dispose() {
    super.dispose();
  }
}
