import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class OfflineScreen extends StatelessWidget {


  const OfflineScreen({Key? key}) : super(key: key);


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/offline2W.json',
            height: 400.0,
            fit: BoxFit.fill,
          ),
          SizedBox(height: 10.0),
          Text(
            "Oups...",
            style: TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10.0),
          Text(
            "Impossible de recuperer les ressources",
            style: TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w300,),
          ),
          Text(
            "Verifier votre connexion internet",
            style: TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w300,),
          ),
        ],
      ),
    );
  }
}