import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const LaserIQApp());
}

class LaserIQApp extends StatelessWidget {
  const LaserIQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Laser IQ',

      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),

      home: const SplashScreen(),
    );
  }
}